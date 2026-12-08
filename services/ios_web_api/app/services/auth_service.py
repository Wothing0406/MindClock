from __future__ import annotations

from datetime import datetime, timedelta, timezone
import secrets
from typing import Any
import uuid

import jwt
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.config import IosWebApiSettings
from app.db import User
from app.envelope import AppError
from app.repositories.auth_repository import AuthRepository
from app.schemas import HandoffRedeemRequest, LoginRequest, RegisterRequest
from app.security import (
    decode_token,
    hash_password,
    is_valid_email,
    issue_tokens,
    normalize_email,
    sha256_hex,
    validate_password_strength,
    verify_password,
)


class AuthService:
    def __init__(self, db: Session, cfg: IosWebApiSettings) -> None:
        self.db = db
        self.cfg = cfg
        self.repo = AuthRepository(db)

    def register(self, body: RegisterRequest) -> dict[str, Any]:
        email = normalize_email(body.email)
        if not is_valid_email(email):
            raise AppError(422, 'INVALID_EMAIL', 'Vui lòng nhập email hợp lệ (VD: ten@gmail.com).')
        ok_pw, pw_msg = validate_password_strength(body.password)
        if not ok_pw:
            raise AppError(422, 'WEAK_PASSWORD', pw_msg or 'Mật khẩu chưa đủ mạnh.')

        if self.repo.get_account_by_email(email) is not None:
            raise AppError(409, 'EMAIL_EXISTS', 'Email này đã có tài khoản. Bạn hãy chuyển sang Đăng nhập.')

        auth_subject = f'loc_{uuid.uuid4().hex[:20]}'
        alias = body.alias.strip() or email.split('@', 1)[0][:32]
        grade_band = body.grade_band.strip() or 'Lớp 12'
        try:
            user = self.repo.create_user_and_account(
                auth_subject=auth_subject,
                email=email,
                password_hash=hash_password(body.password),
                alias=alias,
                grade_band=grade_band,
            )
            self.db.commit()
        except IntegrityError as exc:
            self.db.rollback()
            raise AppError(409, 'EMAIL_EXISTS', 'Email này đã được đăng ký.') from exc

        access, refresh = issue_tokens(uid=user.auth_subject, email=email, cfg=self.cfg)
        return self._session_payload(user=user, email=email, access=access, refresh=refresh)

    def login(self, body: LoginRequest) -> dict[str, Any]:
        email = normalize_email(body.email)
        acc = self.repo.get_account_by_email(email)
        if acc is None or not verify_password(body.password, acc.password_hash):
            raise AppError(401, 'INVALID_CREDENTIALS', 'Email hoặc mật khẩu chưa đúng.')
        user = self.repo.get_user_by_id(acc.user_id)
        if user is None:
            raise AppError(401, 'USER_NOT_FOUND', 'Không tìm thấy hồ sơ người dùng.')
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
