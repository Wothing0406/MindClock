from __future__ import annotations

from datetime import datetime, timedelta, timezone
import json
import secrets
from typing import Any
import urllib.error
import urllib.parse
import urllib.request
import uuid

import jwt
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.config import IosWebApiSettings
from app.db import User
from app.envelope import AppError
from app.repositories.auth_repository import AuthRepository
from app.schemas import GoogleAuthRequest, HandoffRedeemRequest, LoginRequest, RegisterRequest
from app.security import (
    decode_token,
    hash_password,
    issue_tokens,
    normalize_email,
    normalize_selected_subjects,
    sha256_hex,
    validate_password_strength,
    validate_real_email_vi,
    verify_password,
)


class AuthService:
    def __init__(self, db: Session, cfg: IosWebApiSettings) -> None:
        self.db = db
        self.cfg = cfg
        self.repo = AuthRepository(db)

    def get_providers_info(self) -> dict[str, Any]:
        cids = self.cfg.google_client_ids_list
        return {
            'googleEnabled': bool(cids),
            'googleClientId': cids[0] if cids else '',
            'firebaseBridgeEnabled': bool(self.cfg.get_firebase_web_api_key()),
        }

    def register(self, body: RegisterRequest) -> dict[str, Any]:
        email = normalize_email(body.email)
        ok_email, err_code, err_msg = validate_real_email_vi(email)
        if not ok_email:
            raise AppError(422, err_code or 'INVALID_EMAIL', err_msg or 'Vui lòng nhập email hợp lệ.')
        ok_pw, pw_msg = validate_password_strength(body.password)
        if not ok_pw:
            raise AppError(422, 'WEAK_PASSWORD', pw_msg or 'Mật khẩu chưa đủ mạnh.')

        if self.repo.get_account_by_email(email) is not None:
            raise AppError(409, 'EMAIL_EXISTS', 'Email này đã có tài khoản. Bạn hãy chuyển sang Đăng nhập.')

        auth_subject = f'loc_{uuid.uuid4().hex[:20]}'
        alias = body.alias.strip() or email.split('@', 1)[0][:32]
        grade_band = body.grade_band.strip() or 'Lớp 12'
        selected_subjects = normalize_selected_subjects(body.selected_subjects)
        try:
            user = self.repo.create_user_and_account(
                auth_subject=auth_subject,
                email=email,
                password_hash=hash_password(body.password),
                alias=alias,
                grade_band=grade_band,
                selected_subjects=selected_subjects,
            )
            self.db.commit()
        except IntegrityError as exc:
            self.db.rollback()
            raise AppError(409, 'EMAIL_EXISTS', 'Email này đã được đăng ký.') from exc

        access, refresh = issue_tokens(uid=user.auth_subject, email=email, cfg=self.cfg)
        return self._session_payload(user=user, email=email, access=access, refresh=refresh)

    def _try_firebase_password_signin(self, email: str, password: str) -> dict[str, str] | None:
        api_key = self.cfg.get_firebase_web_api_key()
        if not api_key:
            return None
        endpoint = (
            'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key='
            + urllib.parse.quote(api_key, safe='')
        )
        req = urllib.request.Request(
            endpoint,
            data=json.dumps(
                {'email': email, 'password': password, 'returnSecureToken': True}
            ).encode('utf-8'),
            headers={'Content-Type': 'application/json'},
            method='POST',
        )
        try:
            with urllib.request.urlopen(req, timeout=8) as resp:
                if resp.status != 200:
                    return None
                parsed = json.loads(resp.read().decode('utf-8'))
                uid = str(parsed.get('localId') or '').strip()
                if not uid:
                    return None
                return {
                    'uid': uid,
                    'email': normalize_email(str(parsed.get('email') or email)),
                    'displayName': str(parsed.get('displayName') or '').strip(),
                }
        except (urllib.error.URLError, ValueError, TimeoutError):
            return None

    def login(self, body: LoginRequest) -> dict[str, Any]:
        email = normalize_email(body.email)
        acc = self.repo.get_account_by_email(email)
        if acc is not None and verify_password(body.password, acc.password_hash):
            user = self.repo.get_user_by_id(acc.user_id)
            if user is None:
                raise AppError(401, 'USER_NOT_FOUND', 'Không tìm thấy hồ sơ người dùng.')
            access, refresh = issue_tokens(uid=user.auth_subject, email=email, cfg=self.cfg)
            return self._session_payload(user=user, email=email, access=access, refresh=refresh)

        fb_info = self._try_firebase_password_signin(email, body.password)
        if fb_info is not None:
            alias = fb_info['displayName'][:32] or email.split('@', 1)[0][:32]
            user = self.repo.upsert_linked_user_account(
                auth_subject=fb_info['uid'],
                email=email,
                password_hash=hash_password(body.password),
                alias=alias,
            )
            self.db.commit()
            access, refresh = issue_tokens(uid=user.auth_subject, email=email, cfg=self.cfg)
            return self._session_payload(user=user, email=email, access=access, refresh=refresh)

        raise AppError(401, 'INVALID_CREDENTIALS', 'Email hoặc mật khẩu chưa đúng.')

    def login_with_google(self, body: GoogleAuthRequest) -> dict[str, Any]:
        allowed_clients = self.cfg.google_client_ids_list
        if not allowed_clients:
            raise AppError(403, 'GOOGLE_AUTH_DISABLED', 'Đăng nhập Google chưa được bật trên máy chủ này.')
        verify_url = (
            'https://oauth2.googleapis.com/tokeninfo?id_token='
            + urllib.parse.quote(body.id_token.strip(), safe='')
        )
        try:
            with urllib.request.urlopen(verify_url, timeout=8) as resp:
                info = json.loads(resp.read().decode('utf-8'))
        except (urllib.error.URLError, ValueError, TimeoutError) as exc:
            raise AppError(401, 'GOOGLE_TOKEN_INVALID', 'Không xác thực được tài khoản Google.') from exc

        aud = str(info.get('aud') or '').strip()
        sub = str(info.get('sub') or '').strip()
        email = normalize_email(str(info.get('email') or ''))
        if aud not in allowed_clients or not sub or not email:
            raise AppError(401, 'GOOGLE_TOKEN_INVALID', 'Tài khoản Google không thuộc ứng dụng này.')

        uid = f'goog_{sub[:20]}' if len(sub) >= 8 else f'goog_{uuid.uuid4().hex[:20]}'
        alias = (
            body.alias.strip()[:32]
            or str(info.get('name') or '').strip()[:32]
            or email.split('@', 1)[0][:32]
        )
        user = self.repo.upsert_linked_user_account(
            auth_subject=uid,
            email=email,
            password_hash=f'google_oauth${sub[:48]}',
            alias=alias,
        )
        self.db.commit()
        access, refresh = issue_tokens(uid=user.auth_subject, email=email, cfg=self.cfg)
        return self._session_payload(user=user, email=email, access=access, refresh=refresh)

    def refresh(self, raw_refresh_token: str) -> dict[str, Any]:
        if not raw_refresh_token.strip():
            raise AppError(401, 'MISSING_REFRESH', 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.')
        try:
            decoded = decode_token(raw_refresh_token.strip(), self.cfg, expected_type='refresh')
        except jwt.PyJWTError as exc:
            raise AppError(401, 'INVALID_REFRESH', 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.') from exc
        sub = str(decoded.get('sub') or '')
        email = str(decoded.get('email') or '')
        user = self.repo.get_user_by_auth_subject(sub)
        if user is None:
            raise AppError(401, 'USER_NOT_FOUND', 'Tài khoản không còn tồn tại.')
        access, next_refresh = issue_tokens(uid=user.auth_subject, email=email, cfg=self.cfg)
        return self._session_payload(user=user, email=email, access=access, refresh=next_refresh)

    def authenticate_token(self, raw_token: str) -> User:
        clean = raw_token.strip()
        if not clean:
            raise AppError(401, 'UNAUTHORIZED', 'Vui lòng đăng nhập để tiếp tục.')
        try:
            decoded = decode_token(clean, self.cfg, expected_type='access')
        except jwt.ExpiredSignatureError as exc:
            raise AppError(401, 'TOKEN_EXPIRED', 'Phiên đăng nhập vừa hết hạn.') from exc
        except jwt.PyJWTError as exc:
            raise AppError(401, 'INVALID_TOKEN', 'Phiên đăng nhập không hợp lệ.') from exc
        sub = str(decoded.get('sub') or '')
        user = self.repo.get_user_by_auth_subject(sub)
        if user is None:
            raise AppError(401, 'USER_NOT_FOUND', 'Không tìm thấy tài khoản.')
        return user

    def create_safari_handoff(self, user: User) -> dict[str, Any]:
        """Sinh mã 6 số & link manifest động 15 phút để mang phiên từ Safari sang biểu tượng Màn hình chính."""
        six_digit_code = f'{secrets.randbelow(900000) + 100000}'
        url_token = secrets.token_urlsafe(24)
        expires_at = datetime.now(timezone.utc) + timedelta(minutes=15)
        self.repo.create_handoff(
            user_id=user.id,
            code_hash=sha256_hex(six_digit_code),
            token_hash=sha256_hex(url_token),
            expires_at=expires_at,
        )
        self.db.commit()
        return {
            'handoffCode': six_digit_code,
            'handoffToken': url_token,
            'manifestPath': f'/api/v1/pwa/manifest.webmanifest?ht={url_token}',
            'expiresAt': expires_at.isoformat(),
        }

    def redeem_safari_handoff(self, body: HandoffRedeemRequest) -> dict[str, Any]:
        code = body.code.strip().replace(' ', '')
        token = body.token.strip()
        user = self.repo.consume_handoff(
            code_hash=sha256_hex(code) if code else None,
            token_hash=sha256_hex(token) if token else None,
        )
        if user is None:
            self.db.rollback()
            raise AppError(
                400,
                'HANDOFF_INVALID',
                'Mã nối nhanh không đúng hoặc đã quá 15 phút. Bạn hãy lấy mã mới hoặc đăng nhập bằng mật khẩu.',
            )
        self.db.commit()
        email = self.repo.get_email_for_user(user.id)
        access, refresh = issue_tokens(uid=user.auth_subject, email=email, cfg=self.cfg)
        return self._session_payload(user=user, email=email, access=access, refresh=refresh)

    def serialize_user(self, user: User) -> dict[str, Any]:
        wallet = self.repo.get_or_init_wallet(user.id)
        email = self.repo.get_email_for_user(user.id)
        self.db.commit()
        return {
            'userId': user.id,
            'uid': user.auth_subject,
            'email': email,
            'alias': user.alias,
            'gradeBand': user.grade_band,
            'selectedSubjects': list(user.selected_subjects_json or ['TOAN']),
            'coins': wallet.coins,
            'streakShields': wallet.streak_shields,
        }

    def _session_payload(
        self,
        *,
        user: User,
        email: str,
        access: str,
        refresh: str,
    ) -> dict[str, Any]:
        wallet = self.repo.get_or_init_wallet(user.id)
        self.db.commit()
        return {
            'user': {
                'userId': user.id,
                'uid': user.auth_subject,
                'email': email,
                'alias': user.alias,
                'gradeBand': user.grade_band,
                'selectedSubjects': list(user.selected_subjects_json or ['TOAN']),
                'coins': wallet.coins,
                'streakShields': wallet.streak_shields,
            },
            'idToken': access,
            'refreshToken': refresh,
        }
