from pathlib import Path

from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.config import Settings
from app.main import create_app


def _settings(tmp_path: Path) -> Settings:
    db_file = tmp_path / 't129_godot_streak.db'
    return Settings(
        app_env='test',
        database_url=f'sqlite+pysqlite:///{db_file.as_posix()}',
        gemini_api_key=SecretStr('AQ.TEST_FAKE_KEY'),
        gemini_mock_mode=True,
        local_dev_bearer_uid_fallback=True,
    )


def test_godot_web_route_serves_html_and_wasm(tmp_path: Path) -> None:
    godot_index = Path(__file__).resolve().parents[3] / 'game_godot' / 'build' / 'web' / 'index.html'
    if not godot_index.is_file():
        return
    with TestClient(create_app(_settings(tmp_path))) as client:
        r_html = client.get('/godot-game/')
        assert r_html.status_code == 200
        assert 'MindClockHost' in r_html.text

        r_wasm = client.head('/godot-game/index.wasm')
        assert r_wasm.status_code == 200
        assert r_wasm.headers['content-type'].startswith('application/wasm')
