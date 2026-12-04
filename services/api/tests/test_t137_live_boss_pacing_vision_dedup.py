from __future__ import annotations

import base64
from datetime import date
from pathlib import Path

from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.config import Settings
from app.db.models import SubjectMemory, User
from app.main import create_app
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.question_generator import (
    compute_question_dedup_signature,
    cosine_similarity_vec,
    is_duplicate_in_user_history,
    select_60_40_topic_plan,
    validate_anti_triviality,
)
from app.services.subject_memory_service import ensure_memories_for_user


def _settings(tmp_path: Path) -> Settings:
    db_file = (tmp_path / 't137_test.db').as_posix()
    return Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{db_file}',
        gemini_api_key=SecretStr(''),
        gemini_mock_mode=True,
        firestore_sync_enabled=False,
        local_dev_bearer_uid_fallback=True,
        rate_limit_enabled=False,
    )


def _headers(uid: str = 't137_student') -> dict[str, str]:
    return {'Authorization': f'Bearer dev:{uid}'}


def test_t137_9_subject_boss_roster_and_high_level_encounter(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    app = create_app(cfg)
    with TestClient(app) as client:
        roster_res = client.get('/v1/bosses/roster?bossLevel=5&playerLevel=7', headers=_headers('u_boss'))
        assert roster_res.status_code == 200
        body = roster_res.json()
        bosses = body['bosses']
        subj_codes = {b['subjectCode'] for b in bosses}
        required_9 = {
            'TOAN',
            'VAT_LY',
            'HOA_HOC',
            'SINH_HOC',
            'NGU_VAN',
            'LICH_SU',
            'DIA_LY',
            'TIN_HOC',
            'TIENG_ANH',
        }
        assert required_9.issubset(subj_codes)
        for b in bosses:
            assert b['unlocked'] is True
            assert b['difficultyTier'] == 4
            if b['subjectCode'] != 'TIENG_ANH':
                assert b['bossSpriteId'] != 'boss-ngu-phap'
            else:
                assert b['bossSpriteId'] == 'boss-ngu-phap'

        for test_subj in ('TOAN', 'VAT_LY', 'NGU_VAN', 'TIN_HOC', 'TIENG_ANH'):
            enc_res = client.post(
                '/v1/bosses/encounter',
                headers=_headers('u_boss'),
                json={
                    'subjectCode': test_subj,
                    'gradeLevel': 'Lớp 12',
                    'bossLevel': 5,
                    'playerLevel': 7,
                    'includeSolutionForPractice': True,
                },
            )
            assert enc_res.status_code == 200
            enc = enc_res.json()
            assert enc['boss']['subjectCode'] == test_subj
            assert enc['difficultyTier'] == 4
            assert enc['targetScoreBand'] == '8.75-9.75+'
            assert len(enc['questions']) >= 2


def test_t137_realtime_december_pacing_and_60_40_mix(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    app = create_app(cfg)
    with TestClient(app) as _client:
        store, session = FirestoreBankStore.from_default_engine(cfg)
        try:
            user = User(
                id='u_pacing_12',
                auth_subject='u_pacing_12',
                alias='Quang 12',
                grade_band='Lớp 12',
                selected_subjects_json=['TOAN', 'TIN_HOC', 'DIA_LY'],
            )
            session.add(user)
            stale_mem = SubjectMemory(
                user_id=user.id,
                subject_code='TOAN',
                grade_level='Lớp 12',
                current_week=1,
                current_chapter='Chương I: Ứng dụng đạo hàm khảo sát hàm số',
                current_topic='Tính đơn điệu của hàm số',
                mastery_score=55,
            )
            session.add(stale_mem)
            session.commit()

            mems = ensure_memories_for_user(
                session,
                user,
                subject_codes=['TOAN', 'TIN_HOC', 'DIA_LY'],
                target_date=date(2026, 12, 5),
            )
            session.commit()
            math_mem = next(m for m in mems if m.subject_code == 'TOAN')
            assert math_mem.current_week >= 13
            assert 'Vectơ' in math_mem.current_chapter or 'Oxyz' in math_mem.current_topic
            assert 'Tính đơn điệu' not in math_mem.current_topic

            plan_10 = select_60_40_topic_plan(
                store,
                subject='TOAN',
                grade='Lớp 12',
                total_slots=10,
                weak_topics=['khao_sat_ham_so'],
                rng_seed='fixed_t137',
                ref_date=date(2026, 12, 5),
            )
            cur_slots = [p for p in plan_10 if p['mixBucket'] == 'CURRENT_WEEK_60']
            rev_slots = [p for p in plan_10 if p['mixBucket'] == 'SPACED_REVIEW_40']
            assert len(cur_slots) == 6
            assert len(rev_slots) == 4
            assert any('Oxyz' in p['topicTitleVi'] or 'Vectơ' in p['topicTitleVi'] for p in cur_slots)
        finally:
            session.close()


def test_t137_100_percent_dedup_hash_and_embedding_in_user_history(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    app = create_app(cfg)
    hdrs = _headers('u_dedup_strict')
    with TestClient(app) as client:
        me_resp = client.get('/v1/me', headers=hdrs)
        assert me_resp.status_code == 200
        resolved_user_id = me_resp.json()['id']

        seen_stems: list[str] = []
        for _round in range(5):
            res = client.post(
                '/v1/exams/generate',
                headers=hdrs,
                json={
                    'subjectCode': 'TOAN',
                    'gradeLevel': 'Lớp 12',
                    'playerLevel': 6,
                    'bossLevel': 4,
                    'includeSolutionForPractice': True,
                },
            )
            assert res.status_code == 200
            for q in res.json()['questions']:
                seen_stems.append(q['stem'])

        assert len(seen_stems) == 15
        assert len(set(seen_stems)) == 15

        store, session = FirestoreBankStore.from_default_engine(cfg)
        try:
            hist_docs = store.query_documents(
                'user_question_history',
                user_id=resolved_user_id,
                subject='TOAN',
                limit=50,
            )
            assert len(hist_docs) == 15
            sample = hist_docs[0]
            assert len(sample['exactHash']) == 64
            assert len(sample['skeletonHash']) == 64
            assert len(sample['embedding64']) == 64

            dup_flag, reason, _ = is_duplicate_in_user_history(
                store,
                user_id=resolved_user_id,
                subject='TOAN',
                stem=seen_stems[0],
            )
            assert dup_flag is True
            assert reason == 'EXACT_HASH_MATCH'

            sig_a = compute_question_dedup_signature('Tính khoảng cách từ A(1; 2; 3) đến mặt phẳng Oxy.')
            sig_b = compute_question_dedup_signature('Tính khoảng cách từ A(9; 8; 7) đến mặt phẳng Oxy.')
            assert sig_a['skeletonHash'] == sig_b['skeletonHash']
            assert cosine_similarity_vec(sig_a['embedding64'], sig_b['embedding64']) > 0.99
        finally:
            session.close()


def test_t137_anti_triviality_and_handwritten_vision_grading_no_photo_storage(tmp_path: Path) -> None:
    trivial_item = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Đường tiệm cận ngang của đồ thị hàm số y = (2x - 1)/(x + 3) là:',
        'solution': {'stepByStepVi': ['Bước 1: y = 2']},
    }
    ok_anti, _ = validate_anti_triviality(trivial_item, tier=4)
    assert ok_anti is False

    cfg = _settings(tmp_path)
    app = create_app(cfg)
    with TestClient(app) as client:
        gen = client.post(
            '/v1/exams/generate',
            headers=_headers('u_vision'),
            json={'subjectCode': 'TOAN', 'gradeLevel': 'Lớp 12', 'includeSolutionForPractice': True},
        ).json()
        part3_q = next(q for q in gen['questions'] if q['questionFormat'] == 'SHORT_ANSWER')

        fake_png_b64 = base64.b64encode(b'\x89PNG\r\n\x1a\nhandwritten_math_work').decode('ascii')
        grade_res = client.post(
            '/v1/exams/grade-and-review',
            headers=_headers('u_vision'),
            json={
                'submissions': [
                    {
                        'questionId': part3_q['questionId'],
                        'shortAnswerText': '',
                        'handwrittenImageBase64': fake_png_b64,
                        'handwrittenMimeType': 'image/png',
                    }
                ]
            },
        )
        assert grade_res.status_code == 200
        rev = grade_res.json()['reviews'][0]
        assert rev['visionGrading']['visionUsed'] is True
        assert rev['isCorrect'] is True

        store, session = FirestoreBankStore.from_default_engine(cfg)
        try:
            stored_q = store.get_document('generated_questions', part3_q['questionId'])
            assert fake_png_b64 not in str(stored_q)
        finally:
            session.close()
