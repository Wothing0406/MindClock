from datetime import datetime, timedelta, timezone
from pathlib import Path
from types import SimpleNamespace

from cryptography.hazmat.primitives.asymmetric import rsa
from fastapi.testclient import TestClient
import jwt
from pydantic import SecretStr

from app.auth import local_auth, verify_token
from app.config import Settings
from app.main import create_app


def _make_settings(tmp_path: Path, *, app_env: str = 'test') -> Settings:
    db_file = tmp_path / f't115_{app_env}.db'
    return Settings(
        app_env=app_env,
        database_url=f'sqlite+pysqlite:///{db_file.as_posix()}',
        gemini_api_key=SecretStr('AQ.TEST_FAKE_KEY'),
        gemini_mock_mode=True,
        local_auth_enabled=True,
        local_auth_secret='t115_test_secret_key_for_jwt_hs256_at_least_32b',
        local_dev_bearer_uid_fallback=False,
        google_oauth_client_id='test-google-client-id.apps.googleusercontent.com',
    )


def test_t115_blocks_disposable_and_typo_and_non_mx_emails(
    tmp_path: Path, monkeypatch
) -> None:
    app = create_app(_make_settings(tmp_path, app_env='test'))
    with TestClient(app) as client:
        for trash_email in [
            'spam@mailinator.com',
            'temp@10minutemail.com',
            'hocsinh@yopmail.com',
            'sub.user@sub.guerrillamail.com',
        ]:
            res = client.post(
                '/v1/auth/register',
                json={'email': trash_email, 'password': 'Password@123'},
            )
            assert res.status_code == 422, trash_email
            assert res.json()['error']['code'] == 'DISPOSABLE_EMAIL'

        typo = client.post(
            '/v1/auth/register',
            json={'email': 'hocsinh@gmail.con', 'password': 'Password@123'},
        )
        assert typo.status_code == 422
        assert typo.json()['error']['code'] == 'INVALID_EMAIL_TYPO'

        bad_syntax = client.post(
            '/v1/auth/register',
            json={'email': 'bad..dot@gmail.com', 'password': 'Password@123'},
        )
        assert bad_syntax.status_code == 422
        assert bad_syntax.json()['error']['code'] == 'INVALID_EMAIL'

    # Khi non-test env: chặn example.com & domain không có DNS MX record
    local_auth._MX_CACHE.clear()
    monkeypatch.setattr(local_auth, 'has_valid_mx_record', lambda d: d == 'hust.edu.vn')
    prod_settings = _make_settings(tmp_path, app_env='development')
    ok_placeholder, code_placeholder, _ = local_auth.validate_real_email(
        'demo@example.com', settings=prod_settings
    )
    assert not ok_placeholder and code_placeholder == 'DISPOSABLE_EMAIL'

    ok_nomx, code_nomx, _ = local_auth.validate_real_email(
        'user@nonexistent-fake-domain-xyz99.com', settings=prod_settings
    )
    assert not ok_nomx and code_nomx == 'INVALID_EMAIL_DOMAIN'

    ok_real, _, _ = local_auth.validate_real_email(
        'sv@hust.edu.vn', settings=prod_settings
    )
    assert ok_real is True


def test_t115_google_oauth_login_links_user_and_blocks_password_abuse(
    tmp_path: Path, monkeypatch
) -> None:
    private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    public_key = private_key.public_key()

    class _FakeJwksClient:
        def get_signing_key_from_jwt(self, _token: str):
            return SimpleNamespace(key=public_key)

    monkeypatch.setattr(verify_token, 'get_google_oauth_jwks_client', lambda: _FakeJwksClient())

    settings = _make_settings(tmp_path, app_env='test')
    app = create_app(settings)
    with TestClient(app) as client:
        prov = client.get('/v1/auth/providers')
        assert prov.status_code == 200
        assert prov.json()['googleEnabled'] is True
        assert 'apps.googleusercontent.com' in prov.json()['googleClientId']

        now = datetime.now(timezone.utc)
        valid_token = jwt.encode(
            {
                'iss': 'https://accounts.google.com',
                'aud': 'test-google-client-id.apps.googleusercontent.com',
                'sub': '109876543210987654321',
                'email': 'MinhAnh.12A1@gmail.com',
                'email_verified': True,
                'name': 'Minh Anh',
                'iat': int(now.timestamp()),
                'exp': int((now + timedelta(minutes=10)).timestamp()),
            },
            private_key,
            algorithm='RS256',
            headers={'kid': 'test-kid'},
        )
        g_res = client.post('/v1/auth/google', json={'idToken': valid_token})
        assert g_res.status_code == 200, g_res.text
        g_json = g_res.json()
        assert g_json['email'] == 'minhanh.12a1@gmail.com'
        assert g_json['provider'] == 'google'
        assert g_json['emailVerified'] is True
        assert g_json['isNewUser'] is True

        # Đăng nhập Google lần thứ 2 -> isNewUser phải là False
        g_res_2 = client.post('/v1/auth/google', json={'idToken': valid_token})
        assert g_res_2.status_code == 200
        assert g_res_2.json()['isNewUser'] is False

        # Token vừa cấp gọi /v1/me được ngay
        me = client.get('/v1/me', headers={'Authorization': f'Bearer {g_json["idToken"]}'})
        assert me.status_code == 200
        assert me.json()['alias'] == 'Minh Anh'

        # Tài khoản Google-only không thể bị đăng nhập bằng mật khẩu bừa
        pw_try = client.post(
            '/v1/auth/login',
            json={'email': 'minhanh.12a1@gmail.com', 'password': 'Password@123'},
        )
        assert pw_try.status_code == 401

        # Từ chối email chưa xác minh trên Google token
        unverified_token = jwt.encode(
            {
                'iss': 'accounts.google.com',
                'aud': 'test-google-client-id.apps.googleusercontent.com',
                'sub': '999999999999',
                'email': 'unverified@gmail.com',
                'email_verified': False,
                'iat': int(now.timestamp()),
                'exp': int((now + timedelta(minutes=10)).timestamp()),
            },
            private_key,
            algorithm='RS256',
            headers={'kid': 'test-kid'},
        )
        bad_res = client.post('/v1/auth/google', json={'idToken': unverified_token})
        assert bad_res.status_code == 401
        assert bad_res.json()['error']['code'] == 'EMAIL_NOT_VERIFIED'
