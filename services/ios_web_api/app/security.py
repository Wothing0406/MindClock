from __future__ import annotations

from datetime import datetime, timedelta, timezone
import hashlib
import hmac
import os
import re
from urllib.parse import quote

import jwt

from app.config import IosWebApiSettings

LOCAL_AUTH_ISSUER = 'mindclock-local-auth'
ACCESS_COOKIE_NAME = 'mc_ios_access'
REFRESH_COOKIE_NAME = 'mc_ios_refresh'

_EMAIL_RE = re.compile(
    r'^[a-z0-9](?:[a-z0-9._+-]{0,62}[a-z0-9])?@[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)*\.[a-z]{2,24}$'
)

_JARGON_PATTERNS: tuple[re.Pattern[str], ...] = (
    re.compile(r'Nguồn\s*:[^·\n]+', re.IGNORECASE),
    re.compile(r'Gemini[^·\n)]*', re.IGNORECASE),
    re.compile(r'Khuôn\s*mẫu[^·\n)]*', re.IGNORECASE),
    re.compile(r'VNHSGE[-A-Za-z0-9_]*', re.IGNORECASE),
    re.compile(r'(?:Chuẩn\s*)?(?:QĐ\s*764|764/QĐ(?:-BGDĐT)?|GDPT\s*2018)', re.IGNORECASE),
    re.compile(r'\b(?:MULTIPLE_CHOICE|MULTIPLE CHOICE|TRUE_FALSE_4|TRUE_FALSE|SHORT_ANSWER)\b', re.IGNORECASE),
    re.compile(r'\b(?:Nhận\s*biết|Thông\s*hiểu|Vận\s*dụng\s*cao|Vận\s*dụng)\b(?:\s*[–-]\s*(?:Nhận\s*biết|Thông\s*hiểu|Vận\s*dụng\s*cao|Vận\s*dụng))?', re.IGNORECASE),
)

SUBJECT_NAMES_VI: dict[str, str] = {
    'TOAN': 'Toán',
    'VAT_LY': 'Vật lí',
    'HOA_HOC': 'Hóa học',
    'SINH_HOC': 'Sinh học',
    'NGU_VAN': 'Ngữ văn',
    'TIENG_ANH': 'Tiếng Anh',
    'LICH_SU': 'Lịch sử',
    'DIA_LY': 'Địa lí',
    'TIN_HOC': 'Tin học',
    'GDKT_PL': 'Kinh tế & Pháp luật',
}


def subject_label_vi(code: str) -> str:
    return SUBJECT_NAMES_VI.get((code or 'TOAN').strip().upper(), 'Toán')


def clean_student_text(raw: str | None) -> str:
    txt = (raw or '').strip()
    if not txt:
        return ''
    for pat in _JARGON_PATTERNS:
        txt = pat.sub('', txt)
    for _ in range(4):
        txt = re.sub(
            r'\s*\([^()]*(?:điểm|bám sát|tuần học|phần\s+[i123]|gemini|vnhsge|khuôn\s*mẫu)[^()]*\)',
            '',
            txt,
            flags=re.IGNORECASE,
        )
        txt = re.sub(r'\(\s*[·,–-]?\s*\)', '', txt)
    txt = re.sub(r'^Chuyên\s*đề\s*:\s*', '', txt, flags=re.IGNORECASE)
    txt = re.sub(r'(?:\s*[·•–-]\s*){2,}', ' · ', txt)
    txt = txt.strip(' ·•–-,')
    return re.sub(r'\s{2,}', ' ', txt).strip()


def normalize_email(raw: str) -> str:
    return raw.strip().lower()


def is_valid_email(email: str) -> bool:
    return '..' not in email and bool(_EMAIL_RE.match(email))


def validate_password_strength(pw: str) -> tuple[bool, str | None]:
    if len(pw) < 8:
        return False, 'Mật khẩu cần ít nhất 8 ký tự.'
    if not any('A' <= c <= 'Z' for c in pw):
        return False, 'Mật khẩu cần có ít nhất 1 chữ in hoa (A–Z).'
    if not any('a' <= c <= 'z' for c in pw):
        return False, 'Mật khẩu cần có ít nhất 1 chữ thường (a–z).'
    if not any('0' <= c <= '9' for c in pw):
        return False, 'Mật khẩu cần có ít nhất 1 chữ số (0–9).'
    if not any(c in '!@#$%^&*(),.?":{}|<>_-+=[]\\/~`' for c in pw):
        return False, 'Mật khẩu cần có ít nhất 1 ký tự đặc biệt (VD: @, #, !).'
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


def issue_tokens(*, uid: str, email: str, cfg: IosWebApiSettings) -> tuple[str, str]:
    now = datetime.now(timezone.utc)
    secret = cfg.get_jwt_secret()
    access = jwt.encode(
        {
            'iss': LOCAL_AUTH_ISSUER,
            'sub': uid,
            'email': email,
            'typ': 'access',
            'iat': int(now.timestamp()),
            'exp': int((now + timedelta(seconds=cfg.local_auth_access_ttl_seconds)).timestamp()),
        },
        secret,
        algorithm='HS256',
    )
    refresh = jwt.encode(
        {
            'iss': LOCAL_AUTH_ISSUER,
            'sub': uid,
            'email': email,
            'typ': 'refresh',
            'iat': int(now.timestamp()),
            'exp': int((now + timedelta(seconds=cfg.local_auth_refresh_ttl_seconds)).timestamp()),
        },
        secret,
        algorithm='HS256',
    )
    return access, refresh


def decode_token(token: str, cfg: IosWebApiSettings, *, expected_type: str = 'access') -> dict[str, object]:
    payload = jwt.decode(
        token,
        cfg.get_jwt_secret(),
        algorithms=['HS256'],
        issuer=LOCAL_AUTH_ISSUER,
        options={'require': ['exp', 'iss', 'sub', 'typ']},
    )
    if payload.get('typ') != expected_type:
        raise jwt.InvalidTokenError('Sai loại phiên đăng nhập.')
    return payload


def sha256_hex(raw: str) -> str:
    return hashlib.sha256(raw.encode('utf-8')).hexdigest()


def build_ios_shortcut_url(
    *,
    shortcut_name: str,
    local_time: str,
    label: str,
    user_id: str,
) -> tuple[str, str]:
    """Tạo đúng URL Scheme cầu nối Đồng hồ gốc iPhone:
    `shortcuts://run-shortcut?name=[Tên phím tắt]&input=text&text=[GIỜ]|[NHÃN]|[USER_ID]`
    """
    safe_label = (label or 'Báo thức học tập').replace('|', ' - ').strip()[:80]
    raw_text = f'{local_time}|{safe_label}|{user_id}'
    encoded_name = quote(shortcut_name.strip() or 'MindClock_Alarm', safe='')
    encoded_text = quote(raw_text, safe='')
    url = f'shortcuts://run-shortcut?name={encoded_name}&input=text&text={encoded_text}'
    return url, raw_text
