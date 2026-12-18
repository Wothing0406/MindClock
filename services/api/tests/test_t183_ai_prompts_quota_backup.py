from __future__ import annotations

from datetime import timedelta
from pathlib import Path

from fastapi.testclient import TestClient
import httpx

from app.config import Settings
from app.db.base import build_engine, create_session_factory
from app.db.models import AiQuotaCounter
from app.main import create_app
from app.services.ai_quota_backup_service import utc_now
from app.services.ai_system_prompts import (
    AI_ROLE_DEFINITIONS,
    build_cafe_npc_system_prompt,
    build_photo_grader_system_prompt,
    build_socratic_help_system_prompt,
    build_timetable_ocr_system_prompt,
    get_ai_roles_student_summary,
)
from app.services.gemini_service import GeminiService


def _settings(tmp_path: Path, **overrides) -> Settings:
    db_file = tmp_path / 't183_ai_quota.db'
    params = {
        'app_env': 'test',
        'database_url': f'sqlite:///{db_file}',
        'gemini_mock_mode': True,
        'ai_daily_quota_per_user': 3,
        'ai_near_limit_ratio': 0.66,
        'ai_upstream_cooldown_seconds': 30,
    }
    params.update(overrides)
    return Settings(**params)


def test_t183_centralized_system_prompts_and_jargon_free_summary() -> None:
    assert len(AI_ROLE_DEFINITIONS) == 5
    tutor_cn = build_socratic_help_system_prompt('CONG_NGHE_CN', 'Lớp 12')
    tutor_nn = build_socratic_help_system_prompt('CONG_NGHE_NN', 'Lớp 12')
    assert '3 pha' in tutor_cn
    assert 'pH đất trồng' in tutor_nn

    photo_prompt = build_photo_grader_system_prompt('TOAN', 'Lớp 12')
    assert 'uncertain' in photo_prompt
    assert '<server_rubric>' in photo_prompt

    ocr_prompt = build_timetable_ocr_system_prompt()
    assert 'technology_ind' in ocr_prompt
    assert 'technology_agri' in ocr_prompt

    npc_prompt = build_cafe_npc_system_prompt(
        npc_name='Thầy Kiên Toán',
        speech_register='Điềm đạm',
        persona_logic_vi='Gợi mở 3 bước',
        persona_block='Bối cảnh quán cafe',
        active_subject='TOAN',
        grade_level='Lớp 12',
    )
    assert 'Thầy Kiên Toán' in npc_prompt

    banned = ('gemini', 'api', 'token', 'quota', 'prompt', 'cache', 'regex', 'backend')
    for role in get_ai_roles_student_summary():
        joined = f"{role['titleVi']} {role['ruleVi']}".lower()
        for word in banned:
            assert word not in joined


def test_t183_quota_near_limit_auto_backup_owner_isolation_and_resume(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    app = create_app(cfg)
    headers_a = {'Authorization': 'Bearer dev:t183_student_a'}
    headers_b = {'Authorization': 'Bearer dev:t183_student_b'}

    with TestClient(app) as client:
        # 1. Check initial quota status
        st0 = client.get('/v1/ai/quota-status', headers=headers_a)
        assert st0.status_code == 200
        assert st0.json()['status'] == 'ok'
        assert st0.json()['remaining'] == 3

        # 2. First two tutor asks consume 2/3 -> near_limit
        r1 = client.post(
            '/v1/study/help',
            headers=headers_a,
            json={
                'clientSessionId': 'sess_t183_1',
                'subject': 'CONG_NGHE_CN',
                'grade': 'Lớp 12',
                'task': 'Mạch 3 pha',
                'questionText': 'Tính điện áp pha khi Ud = 380V nối sao?',
            },
        )
        assert r1.status_code == 200

        r2 = client.post(
            '/v1/study/help',
            headers=headers_a,
            json={
                'clientSessionId': 'sess_t183_1',
                'subject': 'CONG_NGHE_NN',
                'grade': 'Lớp 12',
                'task': 'Đất trồng pH',
                'questionText': 'Đất chua pH 4.2 bón gì cho an toàn?',
            },
        )
        assert r2.status_code == 200
        assert r2.json()['aiQuota']['status'] == 'near_limit'

        # 3. Save in-progress exam draft backup; ensure raw base64 images are stripped
        bk_save = client.post(
            '/v1/ai/backups',
            headers=headers_a,
            json={
                'clientBackupId': 'draft_exam_cn_01',
                'taskType': 'exam_draft',
                'subjectCode': 'CONG_NGHE_CN',
                'titleVi': 'Bài đang làm Công nghệ (Công nghiệp)',
                'payload': {
                    'currentIdx': 2,
                    'handwrittenImageBase64': 'SECRET_RAW_IMAGE_SHOULD_BE_STRIPPED',
                    'drafts': {'q1': {'chosenOptionIndex': 1}},
                },
                'status': 'saved',
                'reason': 'near_limit',
            },
        )
        assert bk_save.status_code == 200
        saved_bk = bk_save.json()['backup']
        assert 'SECRET_RAW_IMAGE' not in str(saved_bk['payload'])
        assert saved_bk['payload']['handwrittenImageBase64Omitted'] is True

        # 4. Use final 3rd slot, then 4th request hits exhausted -> auto-backup 429
        r3 = client.post(
            '/v1/study/help',
            headers=headers_a,
            json={
                'clientSessionId': 'sess_t183_1',
                'subject': 'TOAN',
                'grade': 'Lớp 12',
                'task': 'Đạo hàm',
                'questionText': 'Tìm cực trị hàm bậc 3',
            },
        )
        assert r3.status_code == 200

        r4 = client.post(
            '/v1/study/help',
            headers=headers_a,
            json={
                'clientSessionId': 'sess_t183_2',
                'subject': 'TOAN',
                'grade': 'Lớp 12',
                'task': 'Oxyz',
                'questionText': 'Khoảng cách từ điểm tới đường thẳng trong Oxyz',
            },
        )
        assert r4.status_code == 429
        err_det = r4.json()['error']
        assert err_det['code'] == 'AI_QUOTA_BACKED_UP'
        auto_bk = err_det['details']['backup']
        assert auto_bk['status'] == 'pending_resume'
        assert auto_bk['taskType'] == 'tutor_ask'
        backup_id = auto_bk['id']

        # 5. Owner A/B isolation: B cannot resume or delete A's backup
        forbid_res = client.post(f'/v1/ai/backups/{backup_id}/resume', headers=headers_b)
        assert forbid_res.status_code == 403
        assert forbid_res.json()['error']['code'] == 'FORBIDDEN_OWNER'

        forbid_del = client.delete(f'/v1/ai/backups/{backup_id}', headers=headers_b)
        assert forbid_del.status_code == 403

        # 6. While still exhausted, resume returns still_waiting cleanly without losing backup
        still_wait = client.post(f'/v1/ai/backups/{backup_id}/resume', headers=headers_a)
        assert still_wait.status_code == 200
        assert still_wait.json()['resumed'] is False
        assert still_wait.json()['status'] == 'still_waiting'

        # 7. Simulate daily reset recovery (used_count -> 0) -> resume executes tutor task!
        eng = build_engine(cfg)
        sf = create_session_factory(eng)
        try:
            with sf() as db:
                for row in db.query(AiQuotaCounter).all():
                    row.used_count = 0
                db.commit()
        finally:
            eng.dispose()

        resumed = client.post(f'/v1/ai/backups/{backup_id}/resume', headers=headers_a)
        assert resumed.status_code == 200
        rj = resumed.json()
        assert rj['resumed'] is True
        assert rj['status'] == 'resumed'
        assert rj['backup']['status'] == 'resumed'
        assert rj['result']['message_vi']


def test_t183_upstream_429_triggers_auto_backup_and_cooldown(tmp_path: Path) -> None:
    cfg = _settings(
        tmp_path,
        gemini_mock_mode=False,
        gemini_api_key='AQ.mock_test_key_only',
        ai_daily_quota_per_user=20,
    )
    use_mock_recovery = {'enabled': False}

    def _429_handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(
            429,
            headers={'Retry-After': '45'},
            json={'error': {'code': 429, 'message': 'RESOURCE_EXHAUSTED'}},
        )

    def _gemini_factory(s: Settings) -> GeminiService:
        if use_mock_recovery['enabled']:
            return GeminiService(
                Settings(app_env='test', database_url=s.database_url, gemini_mock_mode=True)
            )
        return GeminiService(s, transport=httpx.MockTransport(_429_handler))

    app = create_app(cfg, gemini_factory=_gemini_factory)
    headers = {'Authorization': 'Bearer dev:t183_upstream_user'}

    with TestClient(app) as client:
        res = client.post(
            '/v1/study/help',
            headers=headers,
            json={
                'clientSessionId': 'sess_up_429',
                'subject': 'HOA_HOC',
                'grade': 'Lớp 12',
                'task': 'Este',
                'questionText': 'Viết phản ứng xà phòng hóa etyl axetat?',
            },
        )
        assert res.status_code == 429
        det = res.json()['error']
        assert det['code'] == 'AI_QUOTA_BACKED_UP'
        assert det['details']['quotaStatus']['status'] == 'exhausted'
        assert det['details']['backup']['status'] == 'pending_resume'

        # Clear upstream cooldown + switch factory to healthy -> resume completes automatically!
        eng = build_engine(cfg)
        sf = create_session_factory(eng)
        try:
            with sf() as db:
                for row in db.query(AiQuotaCounter).all():
                    if row.scope_key == 'upstream:gemini:cooldown':
                        row.reset_at = utc_now() - timedelta(seconds=5)
                db.commit()
        finally:
            eng.dispose()
        use_mock_recovery['enabled'] = True
        bk_id = det['details']['backup']['id']
        rec = client.post(f'/v1/ai/backups/{bk_id}/resume', headers=headers)
        assert rec.status_code == 200
        assert rec.json()['resumed'] is True
