from __future__ import annotations

from fastapi.testclient import TestClient

from app.config import IosWebApiSettings
from app.main import create_ios_web_app


def test_t180_t181_ios_web_api_health_checks_db(tmp_path) -> None:
    db_file = tmp_path / 'ios_web_health.db'
    cfg = IosWebApiSettings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        local_auth_jwt_secret='t180-ios-secret-for-tests-only-123456',
    )
    app = create_ios_web_app(cfg)
    with TestClient(app) as client:
        res = client.get('/api/v1/health')
        assert res.status_code == 200
        body = res.json()
        assert body['data']['status'] == 'ok'
        assert body['data']['db'] == 'ok'
        assert body['data']['redis'] == 'unconfigured'
