from __future__ import annotations

from pathlib import Path
from unittest.mock import AsyncMock, patch

from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app


def _make_settings(tmp_path: Path, *, gemini_mock_mode: bool = False, api_key: str = '') -> Settings:
    return Settings(
        app_env='test',
        database_url=f'sqlite:///{tmp_path / "t213_ocr.db"}',
        rate_limit_enabled=False,
        gemini_mock_mode=gemini_mock_mode,
        gemini_api_key=api_key,
    )


def test_matrix_image_upload_ocr_uses_gemini_and_runs_alignment_gate(tmp_path: Path):
    app = create_app(_make_settings(tmp_path, gemini_mock_mode=False, api_key='fake-test-key'))
    fake_img = b'\xff\xd8\xff\xe0' + b'0' * 128
    headers = {'Authorization': 'Bearer dev:t213_user_1'}

    with TestClient(app) as client:
        assert client.get('/v1/me', headers=headers).status_code == 200
        with patch(
            'app.services.gemini_service.GeminiService.extract_matrix_text_from_image',
            new=AsyncMock(
                return_value=(
                    'Ma trận kiểm tra giữa kỳ II môn Toán lớp 12. '
                    'Chương 1: Nguyên hàm và tích phân (3 điểm). '
                    'Chương 2: Khảo sát hàm số, đạo hàm và cực trị (4 điểm).'
                )
            ),
        ) as mock_ocr:
            resp = client.post(
                '/v1/matrices/upload',
                headers=headers,
                data={'subjectCode': 'TOAN', 'gradeLevel': 'Lớp 12', 'titleVi': 'Ảnh ma trận Toán'},
                files={'file': ('matran.jpg', fake_img, 'image/jpeg')},
            )
    assert resp.status_code == 200, resp.text
    mock_ocr.assert_awaited_once()
    matrix = resp.json()['data']['matrix']
    assert matrix['sourceKind'] == 'image_ocr'
    assert matrix['subjectCode'] == 'TOAN'
    assert len(matrix['cells']) >= 1


def test_matrix_image_upload_fails_closed_without_gemini_key(tmp_path: Path):
    app = create_app(_make_settings(tmp_path, gemini_mock_mode=False, api_key=''))
    fake_img = b'\x89PNG\r\n\x1a\n' + b'1' * 128
    headers = {'Authorization': 'Bearer dev:t213_user_2'}

    with TestClient(app) as client:
        assert client.get('/v1/me', headers=headers).status_code == 200
        resp = client.post(
            '/v1/matrices/upload',
            headers=headers,
            data={'subjectCode': 'TOAN', 'gradeLevel': 'Lớp 12'},
            files={'file': ('matran.png', fake_img, 'image/png')},
        )
    assert resp.status_code == 503, resp.text
    assert 'OCR_UNAVAILABLE' in resp.text


def test_matrix_txt_upload_never_calls_gemini_ocr(tmp_path: Path):
    app = create_app(_make_settings(tmp_path, gemini_mock_mode=True, api_key=''))
    txt = (
        'Ma trận ôn tập cuối kỳ môn Toán lớp 12: '
        'Nguyên hàm, tích phân, đạo hàm và cực trị hàm số.'
    ).encode('utf-8')
    headers = {'Authorization': 'Bearer dev:t213_user_3'}

    with TestClient(app) as client:
        assert client.get('/v1/me', headers=headers).status_code == 200
        with patch(
            'app.services.gemini_service.GeminiService.extract_matrix_text_from_image',
            new=AsyncMock(),
        ) as mock_ocr:
            resp = client.post(
                '/v1/matrices/upload',
                headers=headers,
                data={'subjectCode': 'TOAN', 'gradeLevel': 'Lớp 12'},
                files={'file': ('decuong.txt', txt, 'text/plain')},
            )
    assert resp.status_code == 200, resp.text
    mock_ocr.assert_not_awaited()
    assert resp.json()['data']['matrix']['sourceKind'] == 'file'
