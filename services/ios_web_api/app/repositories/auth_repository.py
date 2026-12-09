from __future__ import annotations

from datetime import datetime, timezone
import hashlib
import json
from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.db import (
    EmailOtpCode,
    IdempotencyRecord,
    LocalAuthAccount,
    User,
    UserWallet,
    WebAuthHandoff,
)


class AuthRepository:
    def __init__(self, db: Session) -> None:
        self.db = db

    def get_account_by_email(self, email: str) -> LocalAuthAccount | None:
        return self.db.scalar(select(LocalAuthAccount).where(LocalAuthAccount.email == email))

    def get_user_by_id(self, user_id: str) -> User | None:
        return self.db.get(User, user_id)

    def get_user_by_auth_subject(self, auth_subject: str) -> User | None:
        return self.db.scalar(select(User).where(User.auth_subject == auth_subject))

    def get_email_for_user(self, user_id: str) -> str:
        acc = self.db.scalar(select(LocalAuthAccount).where(LocalAuthAccount.user_id == user_id))
        return acc.email if acc is not None else ''

    def get_account_for_user(self, user_id: str) -> LocalAuthAccount | None:
        return self.db.scalar(select(LocalAuthAccount).where(LocalAuthAccount.user_id == user_id))

    def get_latest_otp(self, email: str, purpose: str) -> EmailOtpCode | None:
        stmt = (
            select(EmailOtpCode)
            .where(
                EmailOtpCode.email == email,
                EmailOtpCode.purpose == purpose,
                EmailOtpCode.consumed_at.is_(None),
            )
            .order_by(EmailOtpCode.created_at.desc())
            .limit(1)
        )
        return self.db.scalar(stmt)

    def create_otp_code(
        self,
        *,
        email: str,
        purpose: str,
        code_hash: str,
        expires_at: datetime,
    ) -> EmailOtpCode:
        row = EmailOtpCode(
            email=email,
            purpose=purpose,
            code_hash=code_hash,
            attempts=0,
            expires_at=expires_at,
        )
        self.db.add(row)
        self.db.flush()
        return row

    def get_or_init_wallet(self, user_id: str) -> UserWallet:
        wallet = self.db.get(UserWallet, user_id)
        if wallet is None:
            wallet = UserWallet(user_id=user_id, coins=30, stars=0, break_tickets=0, streak_shields=0)
            self.db.add(wallet)
            self.db.flush()
        return wallet

    def create_user_and_account(
        self,
        *,
        auth_subject: str,
        email: str,
        password_hash: str,
        alias: str,
        grade_band: str,
        selected_subjects: list[str] | None = None,
    ) -> User:
        subjects = list(selected_subjects or ['TOAN', 'VAT_LY', 'HOA_HOC'])
        user = User(
            auth_subject=auth_subject,
            alias=alias,
            grade_band=grade_band,
            selected_subjects_json=subjects,
        )
        self.db.add(user)
        self.db.flush()

        account = LocalAuthAccount(
            user_id=user.id,
            email=email,
            password_hash=password_hash,
        )
        self.db.add(account)
        self.db.add(UserWallet(user_id=user.id, coins=30))
        self.db.flush()
        return user

    def upsert_linked_user_account(
        self,
        *,
        auth_subject: str,
        email: str,
        password_hash: str,
        alias: str,
        grade_band: str = 'Lớp 12',
    ) -> User:
        acc = self.get_account_by_email(email)
        user = self.get_user_by_id(acc.user_id) if acc is not None else None
        if user is None:
            user = self.get_user_by_auth_subject(auth_subject)
        if user is None:
            user = User(
                auth_subject=auth_subject,
                alias=alias,
                grade_band=grade_band,
                selected_subjects_json=['TOAN', 'VAT_LY', 'HOA_HOC'],
            )
            self.db.add(user)
            self.db.flush()
        if acc is None:
            acc = LocalAuthAccount(
                user_id=user.id,
                email=email,
                password_hash=password_hash,
            )
            self.db.add(acc)
        elif password_hash.startswith('scrypt$'):
            acc.password_hash = password_hash
        self.get_or_init_wallet(user.id)
        self.db.flush()
        return user

    def create_handoff(
        self,
        *,
        user_id: str,
        code_hash: str,
        token_hash: str,
        expires_at: datetime,
    ) -> WebAuthHandoff:
        row = WebAuthHandoff(
            user_id=user_id,
            code_hash=code_hash,
            token_hash=token_hash,
            expires_at=expires_at,
        )
        self.db.add(row)
        self.db.flush()
        return row

    def consume_handoff(
        self,
        *,
        code_hash: str | None = None,
        token_hash: str | None = None,
    ) -> User | None:
        now = datetime.now(timezone.utc)
        stmt = select(WebAuthHandoff).where(WebAuthHandoff.consumed_at.is_(None))
        if code_hash:
            stmt = stmt.where(WebAuthHandoff.code_hash == code_hash)
        elif token_hash:
            stmt = stmt.where(WebAuthHandoff.token_hash == token_hash)
        else:
            return None
        row = self.db.scalar(stmt)
        if row is None:
            return None
        exp = row.expires_at if row.expires_at.tzinfo else row.expires_at.replace(tzinfo=timezone.utc)
        if exp <= now:
            return None
        row.consumed_at = now
        self.db.flush()
        return self.db.get(User, row.user_id)

    def lookup_idempotency(
        self,
        *,
        user_id: str,
        route: str,
        key: str | None,
        payload: dict[str, Any],
    ) -> dict[str, Any] | None:
        if not key or not key.strip():
            return None
        rec = self.db.scalar(
            select(IdempotencyRecord).where(
                IdempotencyRecord.user_id == user_id,
                IdempotencyRecord.route == route,
                IdempotencyRecord.key == key.strip()[:120],
            )
        )
        if rec is None:
            return None
        return rec.response_json

    def save_idempotency(
        self,
        *,
        user_id: str,
        route: str,
        key: str | None,
        payload: dict[str, Any],
        response_json: dict[str, Any],
    ) -> None:
        if not key or not key.strip():
            return
        clean_key = key.strip()[:120]
        existing = self.db.scalar(
            select(IdempotencyRecord).where(
                IdempotencyRecord.user_id == user_id,
                IdempotencyRecord.route == route,
                IdempotencyRecord.key == clean_key,
            )
        )
        if existing is not None:
            return
        digest = hashlib.sha256(
            json.dumps(payload, sort_keys=True, ensure_ascii=False).encode('utf-8')
        ).hexdigest()
        self.db.add(
            IdempotencyRecord(
                user_id=user_id,
                route=route,
                key=clean_key,
                payload_hash=digest,
                response_json=response_json,
                status_code=200,
            )
        )
        self.db.flush()
