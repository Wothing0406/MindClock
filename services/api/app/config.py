from functools import lru_cache
from typing import List

from pydantic import Field, SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Cấu hình backend MindClock nạp từ biến môi trường / `.env`.

    `gemini_api_key` dùng kiểu `SecretStr` để không bao giờ lộ ra repr/log.
    """

    model_config = SettingsConfigDict(
        env_file='.env',
        env_file_encoding='utf-8',
        extra='ignore',
    )

    app_env: str = 'development'
    app_host: str = '0.0.0.0'
    app_port: int = 8000
    log_level: str = 'INFO'
    cafe_ranked_enabled: bool = False
    cors_allow_origins: str = (
        'https://mindclock.online,'
        'https://www.mindclock.online,'
        'https://cafe.mindclock.local,'
        'https://appassets.androidplatform.net,'
        'http://localhost:8088,'
        'http://localhost:8000,'
        'http://localhost:3000,'
        'http://10.0.2.2:8000'
    )

    database_url: str = 'sqlite+pysqlite:///./mindclock_local.db'
    redis_url: str = ''

    gemini_api_key: SecretStr = Field(default=SecretStr(''))
    gemini_api_base_url: str = 'https://generativelanguage.googleapis.com'
    gemini_primary_model: str = 'gemini-3-flash-preview'
    gemini_fast_model: str = 'gemini-3.5-flash-lite'
    gemini_batch_model: str = 'gemini-3.5-flash-lite'
    gemini_max_thinking_tokens: int = 256
    gemini_strip_pii_before_llm: bool = True
    gemini_live_model: str = 'gemini-3.1-flash-live-preview'
    gemini_live_api_version: str = 'v1alpha'
    gemini_live_token_ttl_seconds: int = 600
    gemini_timeout_seconds: float = 15.0
    gemini_mock_mode: bool = False
    gemini_tts_model: str = 'gemini-3.8-flash-tts'
    gemini_tts_voice: str = 'Kore'
    gemini_tts_timeout_seconds: float = 45.0

    firebase_project_id: str = ''
    firebase_web_api_key: SecretStr = Field(default=SecretStr(''))
    firestore_database_id: str = 'mindclock-bank'
    firestore_sync_enabled: bool = False
    local_dev_bearer_uid_fallback: bool = True
    local_auth_enabled: bool = True
    local_auth_jwt_secret: SecretStr = Field(
        default=SecretStr('mindclock-local-auth-dev-secret-change-me')
    )
    local_auth_access_ttl_seconds: int = 3600
    local_auth_refresh_ttl_seconds: int = 2592000

    public_base_url: str = 'https://mindclock.online'
    apk_download_redirect_url: str = ''
    google_oauth_client_id: str = ''
    google_oauth_client_ids: str = ''
    email_verify_dns_mx: bool = True
    rate_limit_enabled: bool = True
    rate_limit_auth_per_min: int = 30
    rate_limit_ai_per_min: int = 40
    ai_daily_quota_per_user: int = 80
    ai_near_limit_ratio: float = 0.80
    ai_upstream_cooldown_seconds: int = 120

    smtp_host: str = 'smtp.gmail.com'
    smtp_port: int = 587
    smtp_user: str = ''
    smtp_password: SecretStr = Field(default=SecretStr(''))
    smtp_from_email: str = ''
    resend_from_email: str = ''
    resend_api_key: SecretStr = Field(default=SecretStr(''))
    vapid_public_key: str = ''
    vapid_private_key: SecretStr = Field(default=SecretStr(''))
    vapid_subject: str = 'mailto:hotro@mindclock.online'

    @property
    def cors_origins_list(self) -> List[str]:
        return [
            origin.strip()
            for origin in self.cors_allow_origins.split(',')
            if origin.strip()
        ]

    @property
    def google_client_ids_list(self) -> List[str]:
        raw = ','.join(
            part for part in (self.google_oauth_client_id, self.google_oauth_client_ids) if part
        )
        seen: list[str] = []
        for item in raw.split(','):
            clean = item.strip()
            if clean and clean not in seen:
                seen.append(clean)
        return seen

    @property
    def is_sqlite(self) -> bool:
        return self.database_url.startswith('sqlite')

    @property
    def has_gemini_key(self) -> bool:
        return bool(self.gemini_api_key.get_secret_value().strip())

    def get_gemini_secret(self) -> str:
        return self.gemini_api_key.get_secret_value().strip()

    def get_local_auth_secret(self) -> str:
        return self.local_auth_jwt_secret.get_secret_value().strip()


@lru_cache
def get_settings() -> Settings:
    return Settings()
