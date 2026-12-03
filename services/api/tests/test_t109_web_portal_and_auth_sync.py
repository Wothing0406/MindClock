from pathlib import Path

from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.config import Settings
from app.main import create_app


def _make_settings(tmp_path: Path, *, app_env: str = 'production') -> Settings:
    db_file = tmp_path / f't109_{app_env}.db'
    return Settings(
        app_env=app_env,
        database_url=f'sqlite+pysqlite:///{db_file.as_posix()}',
        gemini_api_key=SecretStr('AQ.TEST_FAKE_KEY'),
        gemini_mock_mode=True,
        local_auth_enabled=True,
        local_auth_secret='t109_test_secret_key_for_jwt_hs256_at_least_32b',
        local_dev_bearer_uid_fallback=False,
    )


def test_t109_web_portal_serves_rockstar_ui_and_assets_safely(tmp_path: Path) -> None:
    app = create_app(_make_settings(tmp_path, app_env='production'))
    with TestClient(app) as client:
        # 1. Production giữ cổng /demo & /product tắt (404), nhưng / và /play và /download hoạt động
        assert client.get('/demo').status_code == 404
        assert client.get('/product').status_code == 404

        home = client.get('/')
        assert home.status_code == 200
        assert 'MindClock Study Cafe' in home.text
        assert 'viewport-fit=cover' in home.text
        assert 'maximum-scale' not in home.text
        for control_id in [
            'cafe-canvas',
            'btn-move-up',
            'btn-move-down',
            'btn-move-left',
            'btn-move-right',
            'btn-interact-npc',
            'btn-boss-toggle',
            'btn-open-auth',
            'slider-bgm',
            'slider-sfx',
        ]:
            assert f'id="{control_id}"' in home.text

        play = client.get('/play', follow_redirects=False)
        assert play.status_code == 307
        assert play.headers['location'] == '/#play-cafe'

        dl = client.get('/download')
        assert dl.status_code == 200
        assert 'mindclock-android.apk' in dl.text

        # 2. CSS / JS / Asset cafe_v2 & WAV audio thật
        css = client.get('/web/portal.css')
        js = client.get('/web/portal.js')
        assert css.status_code == 200 and 'prefers-reduced-motion' in css.text
        assert js.status_code == 200
        for key_name in ['KeyW', 'ArrowUp', 'KeyE', 'ShiftLeft', 'KeyM', '/v1/auth/login']:
            assert key_name in js.text

        map_png = client.get('/cafe-assets/maps/cafe-main.png')
        assert map_png.status_code == 200
        assert len(map_png.content) > 1000

        bgm_wav = client.get('/cafe-audio/bgm/lofi_cafe_loop.wav')
        assert bgm_wav.status_code == 200
        assert bgm_wav.content[:4] == b'RIFF'

        # 3. Chặn path traversal & tuyệt đối không lộ asset ngoài cafe_v2
        assert client.get('/cafe-assets/../pubspec.yaml').status_code == 404
        assert client.get('/cafe-assets/../../AGENTS.md').status_code == 404
        assert client.get('/cafe-audio/../manifest.json').status_code == 404


def test_t109_web_auth_syncs_with_app_api(tmp_path: Path) -> None:
    app = create_app(_make_settings(tmp_path, app_env='test'))
    with TestClient(app) as client:
        reg = client.post(
            '/v1/auth/register',
            json={
                'email': 'webplayer109@mindclock.vn',
                'password': 'Password@123',
                'alias': 'WebPlayer109',
            },
        )
        assert reg.status_code == 200
        token = reg.json()['idToken']

        login = client.post(
            '/v1/auth/login',
            json={
                'email': 'webplayer109@mindclock.vn',
                'password': 'Password@123',
            },
        )
        assert login.status_code == 200
        assert login.json()['alias'] == 'WebPlayer109'

        # Token dùng được cho phòng học app
        rooms = client.get(
            '/v1/study-rooms/public',
            headers={'Authorization': f'Bearer {token}'},
        )
        assert rooms.status_code == 200
        assert 'rooms' in rooms.json()
