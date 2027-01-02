"""T224: Verify /ws/realtime returns clean 4401 (never HTTP 403), answer keys stripped, double-submit blocked & rapid-guess guarded."""
from __future__ import annotations

from pathlib import Path
from fastapi.testclient import TestClient
from starlette.websockets import WebSocketDisconnect

from app.config import IosWebApiSettings
from app.main import create_ios_web_app


def _make_client(tmp_path: Path) -> TestClient:
    cfg = IosWebApiSettings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{(tmp_path / "t224.db").as_posix()}',
        local_auth_jwt_secret='t224_secret_key_must_be_at_least_32_chars_long',
        ios_web_public_url='http://127.0.0.1:5173',
    )
    app = create_ios_web_app(cfg)
    return TestClient(app)


def test_ws_realtime_rejects_unauthenticated_with_4401_not_403(tmp_path: Path) -> None:
    with _make_client(tmp_path) as client:
        with client.websocket_connect('/ws/realtime') as ws:
            try:
                ws.receive_text()
                assert False, 'Expected close 4401'
            except WebSocketDisconnect as exc:
                assert exc.code == 4401

        with client.websocket_connect('/ws/realtime?token=invalid_tok') as ws:
            try:
                ws.receive_text()
                assert False, 'Expected close 4401'
            except WebSocketDisconnect as exc:
                assert exc.code == 4401


def test_boss_anti_bypass_strips_keys_blocks_double_submit_and_flags_rapid_guess(tmp_path: Path) -> None:
    with _make_client(tmp_path) as client:
        reg = client.post(
            '/api/v1/auth/register',
            json={
                'email': 't224_ab@example.com',
                'password': 'StrongPassword123!',
                'alias': 'Minh Khoa',
                'gradeBand': 'Lớp 12',
                'selectedSubjects': ['TOAN'],
            },
        )
        assert reg.status_code == 201
        tok = reg.json()['data']['idToken']
        hdrs = {'Authorization': f'Bearer {tok}'}

        st = client.post(
            '/api/v1/cafe/boss/start',
            headers=hdrs,
            json={'grade': '12', 'subjectCode': 'TOAN'},
        )
        assert st.status_code == 200
        d = st.json()['data']
        q = d['question']
        # Never leak answers before grading
        assert 'correctIndex' not in q
        assert 'shortAnswerCanonical' not in q
        assert 'acceptedAnswers' not in q
        assert 'explanationVi' not in q

        bid = d['battleId']
        qid = q['questionId']

        # Rapid guess (< 1800ms) -> capped damage (<= 12) instead of full 34
        r1 = client.post(
            f'/api/v1/cafe/boss/{bid}/answer',
            headers=hdrs,
            json={'questionId': qid, 'chosenOptionIndex': 0, 'elapsedMs': 400},
        )
        assert r1.status_code == 200
        body1 = r1.json()['data']
        assert body1['damageToBoss'] <= 12

        # Duplicate submit for the exact same questionId must be blocked
        dup = client.post(
            f'/api/v1/cafe/boss/{bid}/answer',
            headers=hdrs,
            json={'questionId': qid, 'chosenOptionIndex': 0, 'elapsedMs': 3000},
        )
        assert dup.status_code in (200, 400, 409)
        if dup.status_code == 200:
            payload = dup.json().get('data') or dup.json()
            assert payload.get('duplicateBlocked') is True or 'đã được chốt' in str(payload)
