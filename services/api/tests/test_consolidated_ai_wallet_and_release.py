"""Consolidated contract & regression suite (replaces fragmented T088/T129/T134/T140/T146/T147/T149-challenger single-test files)."""

from __future__ import annotations

import asyncio
from datetime import date
import json
from pathlib import Path

from fastapi.testclient import TestClient
import httpx
from pydantic import SecretStr

from app.config import Settings
from app.db.base import Base, build_engine, create_session_factory
from app.db.models import User
from app.main import create_app
from app.services.cafe_npc_catalog import get_cafe_npc
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.gemini_service import GeminiService, _parse_json_object
from app.services.learning_profile_service import (
    record_practice_outcome_signal,
    synthesize_subject_learning_profile,
)
from app.services.question_generator import (
    compute_challenge_difficulty_tier,
    pick_random_challenge_angle,
    run_daily_curriculum_warmup,
    sync_daily_curriculum_with_ai_if_needed,
)
from app.services.vnhsge_dynamic_backup import (
    build_diverse_vnhsge_backup_question,
    load_vnhsge_blueprint_index,
)

FORBIDDEN_BLOOM_TAGS = ('Nhận biết', 'Thông hiểu', 'Vận dụng', 'Vận dụng cao')


def test_release_gates_hide_wip_routes_in_production_and_serve_download(tmp_path: Path) -> None:
    cfg = Settings(
        _env_file=None,
        app_env='production',
        database_url=f'sqlite+pysqlite:///{(tmp_path / "prod_gate.db").as_posix()}',
        gemini_api_key=SecretStr('AQ.TEST_FAKE_KEY'),
        gemini_mock_mode=True,
        local_dev_bearer_uid_fallback=False,
        jwt_secret_key='prod-gate-secret-key-at-least-32-bytes!!',
    )
    with TestClient(create_app(cfg)) as client:
        assert client.get('/demo').status_code == 404
        assert client.get('/product').status_code == 404
        dl = client.get('/download')
        assert dl.status_code == 200
        assert 'mindclock-android.apk' in dl.text


def test_gemini_json_unwrap_and_429_model_fallback() -> None:
    raw_array = json.dumps(
        [
            {
                'replyTextVi': 'Để tạo bảng trong HTML, bạn dùng thẻ <table>, <tr>, <th> và <td>.',
                'followUpHintVi': 'Bạn thử tạo bảng 2 hàng 2 cột xem sao?',
            }
        ],
        ensure_ascii=False,
    )
    parsed = _parse_json_object(raw_array)
    assert '<table>' in parsed['replyTextVi']

    s = Settings(
        _env_file=None,
        app_env='test',
        gemini_mock_mode=False,
        gemini_api_key=SecretStr('AQ.TestKey'),
        gemini_primary_model='gemini-pro-latest',
        gemini_fast_model='gemini-3.5-flash',
    )
    called_paths: list[str] = []

    def handler(req: httpx.Request) -> httpx.Response:
        called_paths.append(req.url.path)
        if 'gemini-3.5-flash-lite' in req.url.path:
            return httpx.Response(429, json={'error': {'code': 429, 'message': 'Quota exceeded'}})
        payload = [
            {
                'replyTextVi': 'Dùng <table> bọc ngoài, <tr> tạo hàng, <th> tiêu đề và <td> ô dữ liệu.',
                'vietsubLines': ['Dùng <table> bọc ngoài, <tr> cho hàng.'],
                'followUpHintVi': 'Bạn muốn kẻ viền bằng CSS chứ?',
                'expression': 'happy',
                'gesture': 'talk',
            }
        ]
        return httpx.Response(
            200,
            json={
                'candidates': [
                    {'content': {'parts': [{'text': json.dumps(payload, ensure_ascii=False)}]}}
                ]
            },
        )

    gs = GeminiService(s, transport=httpx.MockTransport(handler))
    npc = get_cafe_npc('anh-khoa-it')
    assert npc is not None
    ans = asyncio.run(
        gs.ask_cafe_npc(
            npc=npc,
            question_text='cách tạo bảng html',
            grade_level='Lớp 12',
            recent_turns=[],
            subject_code='TIN_HOC',
        )
    )
    assert ans.is_fallback is False
    assert ans.model_version == 'gemini-flash-lite-latest'
    assert '<table>' in ans.reply_text_vi
    assert len(called_paths) == 2


def test_vnhsge_blueprint_wallet_shield_and_zero_bloom_jargon(tmp_path: Path) -> None:
    idx = load_vnhsge_blueprint_index()
    assert idx['neverServeVerbatim'] is True
    assert int(idx['totalReferenceEntries']) >= 17000

    seen_topics = {
        build_diverse_vnhsge_backup_question(
            subject='TOAN',
            grade='Lớp 12',
            topic='',
            topic_title_vi='Toán 12',
            q_format='MULTIPLE_CHOICE',
            exam_year=2027,
            seed_nonce=i * 97,
        )['topic']
        for i in range(1, 10)
    }
    assert len(seen_topics) >= 3

    cfg = Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{(tmp_path / "cons.db").as_posix()}',
        allow_dev_bearer=True,
        gemini_mock_mode=True,
        gemini_api_key=SecretStr('AQ.TEST_KEY_REDACTED'),
        jwt_secret_key='consolidated-secret-key-for-testing-32b!',
    )
    with TestClient(create_app(cfg)) as client:
        headers = {'Authorization': 'Bearer dev:cons_wallet:hs12@mindclock.vn'}
        assert client.post(
            '/v1/wallet/earn',
            headers=headers,
            json={
                'sourceType': 'burn_clock',
                'sourceId': 'cons-earn-1',
                'durationMinutes': 45,
                'idempotencyKey': 'cons-earn-1',
            },
        ).status_code == 200
        w = client.get('/v1/wallet', headers=headers)
        assert w.status_code == 200
        assert w.json()['prices']['streakShieldCoins'] == 45
        buy = client.post(
            '/v1/wallet/buy-item',
            headers=headers,
            json={
                'itemType': 'streak_shield',
                'payWith': 'coins',
                'idempotencyKey': 'cons-shield-1',
            },
        )
        assert buy.status_code == 200
        assert buy.json()['wallet']['streakShields'] == 1

        res = client.post(
            '/v1/exams/generate-practice',
            json={'subjectCode': 'TOAN', 'gradeLevel': 'Lớp 12', 'questionCount': 6, 'mcqOnly': True},
        )
        assert res.status_code == 200
        serialized = json.dumps(res.json(), ensure_ascii=False)
        for bad in FORBIDDEN_BLOOM_TAGS:
            assert bad not in serialized
        tier4 = compute_challenge_difficulty_tier(player_level=5, boss_level=4)
        for bad in FORBIDDEN_BLOOM_TAGS:
            assert bad not in tier4['labelVi']
        assert len({pick_random_challenge_angle() for _ in range(20)}) >= 3


def test_daily_ai_sync_once_per_day_and_low_accuracy_profile_invariant(tmp_path: Path) -> None:
    cfg = Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{(tmp_path / "sync_prof.db").as_posix()}',
        allow_dev_bearer=True,
        gemini_mock_mode=False,
        gemini_api_key=SecretStr('AQ.TEST_KEY_REDACTED'),
        jwt_secret_key='sync-prof-secret-key-for-testing-32bytes!',
    )
    engine = build_engine(cfg)
    Base.metadata.create_all(bind=engine)
    sf = create_session_factory(engine)
    ai_calls: list[str] = []

    def handler(request: httpx.Request) -> httpx.Response:
        ai_calls.append(request.url.path)
        body = json.dumps(
            {
                'confirmedWeekTopicTitleVi': 'Nguyên hàm & Tích phân thực tế',
                'freshSubtopics': ['Diện tích hình phẳng', 'Thể tích khối tròn xoay'],
                'trainingHintsVi': 'Chú ý cận tích phân.',
                'freshRealWorldContextVi': 'Điện năng mặt trời',
            },
            ensure_ascii=False,
        )
        return httpx.Response(200, json={'candidates': [{'content': {'parts': [{'text': body}]}}]})

    try:
        with sf() as db:
            store = FirestoreBankStore(db, settings=cfg)
            factory = lambda: httpx.Client(transport=httpx.MockTransport(handler))
            first = sync_daily_curriculum_with_ai_if_needed(
                store, settings=cfg, subject='TOAN', grade='12', ref_date=date(2026, 12, 5), client_factory=factory
            )
            second = sync_daily_curriculum_with_ai_if_needed(
                store, settings=cfg, subject='TOAN', grade='12', ref_date=date(2026, 12, 5), client_factory=factory
            )
            assert len(ai_calls) == 1
            assert first['aiSynced'] is True
            assert second['confirmedWeekTopicTitleVi'] == first['confirmedWeekTopicTitleVi']

            res_warm = run_daily_curriculum_warmup(
                store, settings=cfg, grade_levels=('12',), subjects=('TOAN', 'VAT_LY'), ref_date=date(2026, 12, 5), client_factory=factory
            )
            assert res_warm['pairsChecked'] == 2
            assert len(ai_calls) == 2

            uid = '11111111-2222-3333-4444-555555555555'
            db.add(User(id=uid, auth_subject=f'sub:{uid}', alias='HS', grade_band='Lớp 12'))
            db.commit()
            for idx in range(3):
                record_practice_outcome_signal(
                    store, db, user_id=uid, subject_code='TOAN', grade_level='Lớp 12',
                    topic_id='khao_sat_ham_so', topic_title_vi='Khảo sát hàm số',
                    is_correct=False, misconception_vi=f'Nhầm dấu #{idx}', elapsed_ms=8000,
                )
            record_practice_outcome_signal(
                store, db, user_id=uid, subject_code='TOAN', grade_level='Lớp 12',
                topic_id='khao_sat_ham_so', topic_title_vi='Khảo sát hàm số',
                is_correct=True, elapsed_ms=8000,
            )
            db.commit()
            prof = synthesize_subject_learning_profile(
                store, db, user_id=uid, subject_code='TOAN', grade_level='Lớp 12'
            )
            assert 'khao_sat_ham_so' in prof['weakTopics']
            assert 'khao_sat_ham_so' not in prof['strongTopics']
    finally:
        engine.dispose()
