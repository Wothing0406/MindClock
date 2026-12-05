from __future__ import annotations

from pathlib import Path
from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app


def _make_client(tmp_path) -> TestClient:
    db_file = tmp_path / 't132_npc_tts.db'
    settings = Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        allow_dev_bearer=True,
        gemini_mock_mode=True,
        jwt_secret_key='t132-secret-key-for-testing-only-32bytes!',
    )
    return TestClient(create_app(settings))


def test_t132_npc_ask_vietsub_and_graceful_audio_fallback(tmp_path) -> None:
    with _make_client(tmp_path) as client:
        headers = {'Authorization': 'Bearer dev:t132_student:t132@example.com'}
        res = client.post(
            '/v1/cafe/npc/ask',
            headers=headers,
            json={
                'npcId': 'ms-vy-anh',
                'gradeLevel': 'Lớp 12',
                'subjectCode': 'TIENG_ANH',
                'questionText': 'Khi nào dùng đảo ngữ Hardly...when ạ?',
                'includeAudio': True,
            },
        )
        assert res.status_code == 200, res.text
        data = res.json()
        assert data['npcId'] == 'ms-vy-anh'
        assert len(data['replyTextVi']) > 10
        assert data['replyVi'] == data['replyTextVi']
        assert isinstance(data['vietsubLines'], list) and len(data['vietsubLines']) >= 1
        # Khi gemini_mock_mode=True, server không được nổ lỗi 500 mà trả audioWavBase64=None để client tự đọc bằng Android vi-VN TTS
        assert 'audioWavBase64' in data


def test_t132_portal_js_no_longer_renders_raw_subject_enum() -> None:
    portal_js = (
        Path(__file__).resolve().parents[1] / 'app' / 'web' / 'portal.js'
    ).read_text(encoding='utf-8')
    assert 'Đấu Boss (${subjVi})' in portal_js
    assert 'Đặt đồng hồ môn ${subjVi}' in portal_js
    assert 'Đấu Boss AI' not in portal_js
    assert 'Đấu Boss (${subj})' not in portal_js
