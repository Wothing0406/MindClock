from __future__ import annotations

from datetime import datetime, timedelta, timezone
import hashlib
import hmac
import os
import re
import time

import httpx
import jwt

from app.config import Settings

LOCAL_AUTH_ISSUER = 'mindclock-local-auth'
_EMAIL_RE = re.compile(
    r'^[a-z0-9](?:[a-z0-9._+-]{0,62}[a-z0-9])?@[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)*\.[a-z]{2,24}$'
)

DISPOSABLE_EMAIL_DOMAINS: frozenset[str] = frozenset({
    '0-mail.com', '10minutemail.com', '10minutemail.net', '33mail.com',
    'burnermail.io', 'crazymailing.com', 'dispostable.com', 'dropmail.me',
    'emailfake.com', 'emailondeck.com', 'fakeinbox.com', 'fakemail.net',
    'getairmail.com', 'getnada.com', 'guerrillamail.com', 'guerrillamail.net',
    'guerrillamail.org', 'harakirimail.com', 'inboxbear.com', 'incognitomail.org',
    'mailcatch.com', 'maildrop.cc', 'mailinator.com', 'mailnesia.com',
    'mintemail.com', 'moakt.com', 'mohmal.com', 'mytemp.email',
    'sharklasers.com', 'spambog.com', 'spamgourmet.com', 'temp-mail.io',
    'temp-mail.org', 'tempail.com', 'tempmail.com', 'tempmailo.com',
    'tempr.email', 'throwawaymail.com', 'trash-mail.com', 'trashmail.com',
    'trashmail.net', 'wegwerfemail.de', 'yopmail.com', 'yopmail.fr', 'yopmail.net',
})

PLACEHOLDER_EMAIL_DOMAINS: frozenset[str] = frozenset({
    'example.com', 'example.org', 'example.net', 'test.com', 'localhost.com',
})

COMMON_EMAIL_TYPOS: dict[str, str] = {
    'gmai.com': 'gmail.com',
    'gmial.com': 'gmail.com',
    'gmal.com': 'gmail.com',
    'gmail.con': 'gmail.com',
    'gmail.cm': 'gmail.com',
    'gmail.co': 'gmail.com',
    'gnail.com': 'gmail.com',
    'yaho.com': 'yahoo.com',
    'yahoo.con': 'yahoo.com',
    'hotmai.com': 'hotmail.com',
    'hotmail.con': 'hotmail.com',
    'outlok.com': 'outlook.com',
    'outlook.con': 'outlook.com',
    'iclod.com': 'icloud.com',
    'icloud.con': 'icloud.com',
}

TRUSTED_MAIL_PROVIDERS: frozenset[str] = frozenset({
    'gmail.com', 'googlemail.com', 'outlook.com', 'hotmail.com', 'live.com',
    'icloud.com', 'me.com', 'yahoo.com', 'yahoo.com.vn', 'proton.me', 'protonmail.com',
})

# shortcut: in-memory MX cache (TTL 1h); good for single worker without extra DNS dependency
_MX_CACHE: dict[str, tuple[bool, float]] = {}


def normalize_email(raw: str) -> str:
    return raw.strip().lower()


def validate_email_format(email: str) -> bool:
    if '..' in email:
        return False
    return bool(_EMAIL_RE.match(email))


def _is_disposable_domain(domain: str) -> bool:
    if domain.endswith(('.invalid', '.local', '.localhost', '.onion')):
        return True
    parts = domain.split('.')
    for i in range(max(1, len(parts) - 1)):
        suffix = '.'.join(parts[i:])
        if suffix in DISPOSABLE_EMAIL_DOMAINS:
            return True
    return False


def has_valid_mx_record(domain: str) -> bool:
    if domain in TRUSTED_MAIL_PROVIDERS:
        return True
    now = time.monotonic()
    cached = _MX_CACHE.get(domain)
    if cached is not None and cached[1] > now:
        return cached[0]
    try:
        res = httpx.get(
            'https://dns.google/resolve',
            params={'name': domain, 'type': 'MX'},
            timeout=2.0,
        )
        if res.status_code != 200:
            return True
        data = res.json()
        status_code = data.get('Status')
        answers = data.get('Answer') or []
        valid = status_code == 0 and any(a.get('type') == 15 for a in answers)
        _MX_CACHE[domain] = (valid, now + 3600.0)
        return valid
    except Exception:
        return True


def validate_real_email(
    email: str,
    *,
    settings: Settings | None = None,
    check_dns_mx: bool | None = None,
) -> tuple[bool, str, str | None]:
    if not validate_email_format(email):
        return False, 'INVALID_EMAIL', 'Vui lòng nhập địa chỉ email hợp lệ (VD: ten@gmail.com).'

    domain = email.rsplit('@', 1)[1]
    if domain in COMMON_EMAIL_TYPOS:
        suggest = COMMON_EMAIL_TYPOS[domain]
        return (
            False,
            'INVALID_EMAIL_TYPO',
            f'Tên miền "@{domain}" có vẻ bị gõ nhầm. Ý bạn là "@{suggest}"?',
        )

    if _is_disposable_domain(domain):
        return (
            False,
            'DISPOSABLE_EMAIL',
            'Không chấp nhận email dùng một lần hoặc email rác. Vui lòng dùng email thật.',
        )

    is_test_env = settings is not None and settings.app_env.lower() == 'test'
    if not is_test_env and (
        domain in PLACEHOLDER_EMAIL_DOMAINS or domain.endswith(('.test', '.example'))
    ):
        return (
            False,
            'DISPOSABLE_EMAIL',
            'Vui lòng sử dụng địa chỉ email thật thay vì email mẫu.',
        )

    should_check_mx = (
        check_dns_mx
        if check_dns_mx is not None
        else (not is_test_env and (settings is None or settings.email_verify_dns_mx))
    )
    if should_check_mx and not has_valid_mx_record(domain):
        return (
            False,
            'INVALID_EMAIL_DOMAIN',
            f'Tên miền "@{domain}" không tồn tại hoặc không nhận được email thật.',
        )

    return True, '', None


def is_strong_password(password: str) -> tuple[bool, str | None]:
    if len(password) < 8:
        return False, 'Mật khẩu phải có ít nhất 8 ký tự.'
    if not any('A' <= c <= 'Z' for c in password):
        return False, 'Mật khẩu phải có ít nhất 1 chữ cái in hoa (A–Z).'
    if not any('a' <= c <= 'z' for c in password):
        return False, 'Mật khẩu phải có ít nhất 1 chữ cái thường (a–z).'
    if not any('0' <= c <= '9' for c in password):
        return False, 'Mật khẩu phải có ít nhất 1 chữ số (0–9).'
    if not any(c in '!@#$%^&*(),.?":{}|<>_-+=[]\\/~`' for c in password):
        return False, 'Mật khẩu phải có ít nhất 1 ký tự đặc biệt.'
    return True, None


def hash_password(password: str) -> str:
    salt = os.urandom(16)
    derived = hashlib.scrypt(
        password.encode('utf-8'),
        salt=salt,
        n=16384,
        r=8,
        p=1,
        dklen=32,
    )
    return f'scrypt${salt.hex()}${derived.hex()}'


def verify_password(password: str, stored_hash: str) -> bool:
    parts = stored_hash.split('$')
    if len(parts) != 3 or parts[0] != 'scrypt':
        return False
    try:
        salt = bytes.fromhex(parts[1])
        expected = bytes.fromhex(parts[2])
    except ValueError:
        return False
    candidate = hashlib.scrypt(
        password.encode('utf-8'),
        salt=salt,
        n=16384,
        r=8,
        p=1,
        dklen=32,
    )
    return hmac.compare_digest(candidate, expected)


def issue_auth_tokens(
    *,
    uid: str,
    email: str,
    settings: Settings,
) -> tuple[str, str]:
    now = datetime.now(timezone.utc)
    secret = settings.get_local_auth_secret()
    access_payload = {
        'iss': LOCAL_AUTH_ISSUER,
        'sub': uid,
        'email': email,
        'typ': 'access',
        'iat': int(now.timestamp()),
        'exp': int(
            (now + timedelta(seconds=settings.local_auth_access_ttl_seconds)).timestamp()
        ),
    }
    refresh_payload = {
        'iss': LOCAL_AUTH_ISSUER,
        'sub': uid,
        'email': email,
        'typ': 'refresh',
        'iat': int(now.timestamp()),
        'exp': int(
            (now + timedelta(seconds=settings.local_auth_refresh_ttl_seconds)).timestamp()
        ),
    }
    access_token = jwt.encode(access_payload, secret, algorithm='HS256')
    refresh_token = jwt.encode(refresh_payload, secret, algorithm='HS256')
    return access_token, refresh_token


def decode_local_auth_token(
    token: str,
    settings: Settings,
    *,
    expected_type: str = 'access',
) -> dict[str, object]:
    payload = jwt.decode(
        token,
        settings.get_local_auth_secret(),
        algorithms=['HS256'],
        issuer=LOCAL_AUTH_ISSUER,
        options={'require': ['exp', 'iss', 'sub', 'typ']},
    )
    if payload.get('typ') != expected_type:
        raise jwt.InvalidTokenError('Sai loại token.')
    return payload
