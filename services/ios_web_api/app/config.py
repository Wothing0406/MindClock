from __future__ import annotations

from functools import lru_cache
from pydantic import Field, SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class IosWebApiSettings(BaseSettings):
    """Cấu hình cho Web BFF API tách riêng (`services/ios_web_api`), dùng chung PostgreSQL & Redis với Android."""

    model_config = SettingsConfigDict(
        env_file='.env',
        env_file_encoding='utf-8',
        extra='ignore',
    )

    app_env: str = 'development'
    app_host: str = '0.0.0.0'
    app_port: int = 8010
    database_url: str = 'sqlite+pysqlite:///./mindclock_local.db'
    redis_url: str = ''

    local_auth_jwt_secret: SecretStr = Field(
        default=SecretStr('mindclock-local-auth-dev-secret-change-me')
    )
    local_auth_access_ttl_seconds: int = 3600
    local_auth_refresh_ttl_seconds: int = 2592000

    ios_shortcut_name: str = 'MindClock_Alarm'
    ios_shortcut_icloud_url: str = ''
    ios_web_public_url: str = 'http://localhost:5174'

    firebase_web_api_key: SecretStr = Field(default=SecretStr(''))
    google_oauth_client_id: str = ''
    google_oauth_client_ids: str = ''

    smtp_host: str = 'smtp.gmail.com'
    smtp_port: int = 587
    smtp_user: str = ''
    smtp_password: SecretStr = Field(default=SecretStr(''))
    smtp_from_email: str = ''
    resend_from_email: str = ''
    resend_api_key: SecretStr = Field(default=SecretStr(''))

    cors_allow_origins: str = (
        'http://localhost:5174,'
        'http://127.0.0.1:5174,'
        'http://localhost:8088,'
        'http://127.0.0.1:8088'
    )

    @property
    def is_sqlite(self) -> bool:
        return self.database_url.startswith('sqlite')

    @property
    def cors_origins_list(self) -> list[str]:
        return [o.strip() for o in self.cors_allow_origins.split(',') if o.strip()]

    @property
    def google_client_ids_list(self) -> list[str]:
        raw = ','.join(
            part for part in (self.google_oauth_client_id, self.google_oauth_client_ids) if part
        )
        seen: list[str] = []
        for item in raw.split(','):
            clean = item.strip()
            if clean and clean not in seen:
                seen.append(clean)
        return seen

    def get_firebase_web_api_key(self) -> str:
        return self.firebase_web_api_key.get_secret_value().strip()

    def get_jwt_secret(self) -> str:
        val = self.local_auth_jwt_secret.get_secret_value().strip()
        return val or 'mindclock-local-auth-dev-secret-change-me'


@lru_cache(maxsize=1)
def get_settings() -> IosWebApiSettings:
    return IosWebApiSettings()
