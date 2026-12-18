from __future__ import annotations

from datetime import datetime, timedelta, timezone
from email.message import EmailMessage
import json
import logging
import secrets
import smtplib
from typing import Any
import urllib.error
import urllib.parse
import urllib.request
import uuid

import jwt
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.config import IosWebApiSettings
from app.db import EvolvingFirestoreDoc, User
from app.envelope import AppError
from app.repositories.auth_repository import AuthRepository
from app.schemas import (
    ChangePasswordRequest,
    EmailVerifyCodeRequest,
    ForgotPasswordRequest,
    GoogleAuthRequest,
    HandoffRedeemRequest,
    LoginRequest,
    RegisterRequest,
    ResetPasswordRequest,
)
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


logger = logging.getLogger(__name__)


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

        auto_otp: dict[str, Any] = {}
        try:
            auto_otp = self._issue_and_send_otp(
                email=email, purpose='verify_email', allow_instant_code=True
            )
        except AppError:
            auto_otp = {'sent': False}

        access, refresh = issue_tokens(uid=user.auth_subject, email=email, cfg=self.cfg)
        sess = self._session_payload(user=user, email=email, access=access, refresh=refresh)
        sess['verificationSent'] = bool(auto_otp.get('sent'))
        sess['emailVerificationSent'] = bool(auto_otp.get('sent'))
        if auto_otp.get('instantVerifyCode'):
            sess['instantVerifyCode'] = auto_otp['instantVerifyCode']
        if auto_otp.get('devPreviewCode'):
            sess['devPreviewCode'] = auto_otp['devPreviewCode']
        return sess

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
        google_email_verified = str(info.get('email_verified', 'true')).strip().lower() in {'true', '1'}
        if aud not in allowed_clients or not sub or not email or not google_email_verified:
            raise AppError(401, 'GOOGLE_TOKEN_INVALID', 'Tài khoản Google không thuộc ứng dụng này.')

        uid = f'goog_{sub[:20]}' if len(sub) >= 8 else f'goog_{uuid.uuid4().hex[:20]}'
        alias = (
            body.alias.strip()[:32]
            or str(info.get('name') or '').strip()[:32]
            or email.split('@', 1)[0][:32]
        )
        existing_acc = self.repo.get_account_by_email(email)
        was_unverified = existing_acc is not None and existing_acc.email_verified_at is None
        user = self.repo.upsert_linked_user_account(
            auth_subject=uid,
            email=email,
            password_hash=f'google_oauth${sub[:48]}',
            alias=alias,
        )
        acc = self.repo.get_account_for_user(user.id)
        if acc is not None and (was_unverified or acc.email_verified_at is None):
            acc.password_hash = f'google_oauth${sub[:48]}'
            acc.email_verified_at = datetime.now(timezone.utc)
        self.db.commit()

        access, refresh = issue_tokens(uid=user.auth_subject, email=email, cfg=self.cfg)
        sess = self._session_payload(user=user, email=email, access=access, refresh=refresh)
        sess['verificationSent'] = False
        sess['emailVerificationSent'] = False
        return sess

    def _deliver_otp_email(self, *, recipient_email: str, code: str, purpose: str) -> bool:
        is_reset = purpose == 'reset_password'
        subject = (
            f'Mã đặt lại mật khẩu MindClock: {code}'
            if is_reset
            else f'Mã xác nhận hộp thư MindClock: {code}'
        )
        action_vi = 'đặt lại mật khẩu mới' if is_reset else 'xác nhận địa chỉ email của bạn'
        text_body = (
            f'Chào bạn,\n\n'
            f'Mã 6 số để {action_vi} trên MindClock là: {code}\n'
            f'Mã có hiệu lực trong 10 phút. Tuyệt đối không chia sẻ mã này cho người khác.\n\n'
            f'Chúc bạn học tập hiệu quả!\nMindClock'
        )
        html_body = (
            '<div style="font-family:system-ui,-apple-system,sans-serif;max-width:480px;margin:0 auto;'
            'padding:24px;border:1px solid #e6dcc8;border-radius:14px;background:#faf5eb;color:#1e2420">'
            '<h2 style="margin:0 0 12px 0;color:#1f6e58">MindClock</h2>'
            f'<p style="margin:0 0 14px 0;line-height:1.5">Mã 6 số để <strong>{action_vi}</strong> của bạn là:</p>'
            '<div style="font-size:32px;font-weight:800;letter-spacing:6px;text-align:center;'
            'padding:14px;border-radius:10px;background:#ffffff;border:2px solid #1f6e58;color:#1f6e58">'
            f'{code}</div>'
            '<p style="margin:14px 0 0 0;font-size:13px;color:#5c645e">Mã có hiệu lực trong 10 phút.</p>'
            '</div>'
        )

        resend_key = self.cfg.resend_api_key.get_secret_value().strip()
        smtp_user = self.cfg.smtp_user.strip()
        explicit_from = self.cfg.resend_from_email.strip() or self.cfg.smtp_from_email.strip()
        from_addr = (
            explicit_from
            or (smtp_user if '<' in smtp_user else (f'MindClock <{smtp_user}>' if smtp_user else ''))
            or 'MindClock <noreply@mindclock.online>'
        )
        if resend_key:
            req = urllib.request.Request(
                'https://api.resend.com/emails',
                data=json.dumps(
                    {
                        'from': from_addr,
                        'to': [recipient_email],
                        'subject': subject,
                        'text': text_body,
                        'html': html_body,
                    }
                ).encode('utf-8'),
                headers={
                    'Authorization': f'Bearer {resend_key}',
                    'Content-Type': 'application/json',
                    'User-Agent': 'MindClockMailer/1.0',
                },
                method='POST',
            )
            try:
                with urllib.request.urlopen(req, timeout=10) as resp:
                    if 200 <= resp.status < 300:
                        return True
            except urllib.error.URLError as exc:
                logger.warning('OTP email delivery via Resend failed: %s', type(exc).__name__)
                raise AppError(
                    502,
                    'EMAIL_SEND_FAILED',
                    'Chưa gửi được mã về hộp thư lúc này. Bạn hãy thử lại sau ít giây nhé.',
                ) from exc

        smtp_pw = self.cfg.smtp_password.get_secret_value().strip()
        if smtp_user and smtp_pw:
            smtp_host = self.cfg.smtp_host.strip() or 'smtp.gmail.com'
            smtp_port = int(self.cfg.smtp_port or 587)
            compact_pw = smtp_pw.replace(' ', '')
            if 'gmail.com' in smtp_host.lower() or (' ' in smtp_pw and len(compact_pw) == 16):
                smtp_pw = compact_pw
            msg = EmailMessage()
            msg['Subject'] = subject
            msg['From'] = from_addr
            msg['To'] = recipient_email
            msg.set_content(text_body)
            msg.add_alternative(html_body, subtype='html')
            try:
                if smtp_port == 465:
                    with smtplib.SMTP_SSL(smtp_host, smtp_port, timeout=12) as client:
                        client.ehlo()
                        client.login(smtp_user, smtp_pw)
                        client.send_message(msg)
                else:
                    with smtplib.SMTP(smtp_host, smtp_port, timeout=12) as client:
                        client.ehlo()
                        client.starttls()
                        client.ehlo()
                        client.login(smtp_user, smtp_pw)
                        client.send_message(msg)
                return True
            except Exception as exc:  # noqa: BLE001
                logger.warning(
                    'OTP email delivery via SMTP %s:%s failed: %s',
                    smtp_host,
                    smtp_port,
                    type(exc).__name__,
                )
                raise AppError(
                    502,
                    'EMAIL_SEND_FAILED',
                    'Không kết nối được hộp thư gửi mã. Bạn kiểm tra lại địa chỉ email hoặc thử lại sau ít giây.',
                ) from exc

        if self.cfg.app_env.lower() in {'development', 'test', 'local'}:
            return False

        raise AppError(
            503,
            'MAILER_NOT_CONFIGURED',
            'Máy chủ chưa bật hộp thư gửi mã tự động.',
        )

    def _issue_and_send_otp(
        self,
        *,
        email: str,
        purpose: str,
        allow_instant_code: bool = False,
    ) -> dict[str, Any]:
        now = datetime.now(timezone.utc)
        from app.db import EmailOtpCode

        recent_rows = list(
            self.db.scalars(
                select(EmailOtpCode)
                .where(
                    EmailOtpCode.email == email,
                    EmailOtpCode.purpose == purpose,
                    EmailOtpCode.consumed_at.is_(None),
                )
                .order_by(EmailOtpCode.created_at.desc())
                .limit(2)
            )
        )
        if len(recent_rows) >= 2:
            second_latest = recent_rows[1]
            created = (
                second_latest.created_at
                if second_latest.created_at.tzinfo
                else second_latest.created_at.replace(tzinfo=timezone.utc)
            )
            elapsed = (now - created).total_seconds()
            if elapsed < 45:
                wait_s = max(1, int(45 - elapsed))
                raise AppError(
                    429,
                    'OTP_COOLDOWN',
                    f'Mã vừa được gửi. Bạn vui lòng đợi {wait_s} giây trước khi yêu cầu gửi lại nhé.',
                )

        six_code = f'{secrets.randbelow(900000) + 100000}'
        sent_live = self._deliver_otp_email(recipient_email=email, code=six_code, purpose=purpose)
        self.repo.create_otp_code(
            email=email,
            purpose=purpose,
            code_hash=sha256_hex(six_code),
            expires_at=now + timedelta(minutes=10),
        )
        self.db.commit()
        payload: dict[str, Any] = {
            'sent': True,
            'deliveredByEmail': bool(sent_live),
            'email': email,
            'expiresInSeconds': 600,
            'messageVi': (
                f'Đã gửi mã 6 số tới hộp thư {email}. Bạn kiểm tra cả mục Hộp thư đến và Thư rác nhé.'
                if sent_live
                else f'Đã cấp mã xác thực 6 số cho tài khoản {email}.'
            ),
        }
        is_dev_env = self.cfg.app_env.lower() in {'development', 'test', 'local'}
        if not sent_live and is_dev_env:
            payload['devPreviewCode'] = six_code
            if allow_instant_code:
                payload['instantVerifyCode'] = six_code
        return payload

    def _verify_and_consume_otp(self, *, email: str, purpose: str, raw_code: str) -> None:
        clean_code = raw_code.strip().replace(' ', '')
        if len(clean_code) != 6 or not clean_code.isdigit():
            raise AppError(422, 'INVALID_OTP_FORMAT', 'Mã xác nhận gồm đúng 6 chữ số.')
        row = self.repo.get_latest_otp(email, purpose)
        if row is None:
            raise AppError(400, 'OTP_NOT_FOUND', 'Chưa có mã xác nhận hoặc mã đã được sử dụng.')
        now = datetime.now(timezone.utc)
        exp = row.expires_at if row.expires_at.tzinfo else row.expires_at.replace(tzinfo=timezone.utc)
        if exp <= now:
            raise AppError(400, 'OTP_EXPIRED', 'Mã 6 số đã quá hạn 10 phút. Bạn hãy bấm gửi mã mới nhé.')
        if row.attempts >= 5:
            raise AppError(429, 'OTP_TOO_MANY_ATTEMPTS', 'Bạn đã nhập sai quá 5 lần. Vui lòng yêu cầu gửi mã mới.')
        if row.code_hash != sha256_hex(clean_code):
            row.attempts += 1
            self.db.commit()
            left = max(0, 5 - row.attempts)
            raise AppError(
                400,
                'OTP_MISMATCH',
                f'Mã 6 số chưa đúng (còn {left} lần thử).',
            )
        row.consumed_at = now
        self.db.flush()

    def send_email_verification(self, user: User) -> dict[str, Any]:
        acc = self.repo.get_account_for_user(user.id)
        if acc is None or not acc.email:
            raise AppError(400, 'NO_EMAIL', 'Tài khoản chưa gắn địa chỉ email.')
        if acc.email_verified_at is not None:
            return {
                'sent': False,
                'alreadyVerified': True,
                'email': acc.email,
                'messageVi': 'Hộp thư của bạn đã được xác thực trước đó.',
            }
        return self._issue_and_send_otp(
            email=acc.email, purpose='verify_email', allow_instant_code=True
        )

    def confirm_email_verification(self, user: User, body: EmailVerifyCodeRequest) -> dict[str, Any]:
        acc = self.repo.get_account_for_user(user.id)
        if acc is None or not acc.email:
            raise AppError(400, 'NO_EMAIL', 'Tài khoản chưa gắn địa chỉ email.')
        if acc.email_verified_at is None:
            self._verify_and_consume_otp(
                email=acc.email, purpose='verify_email', raw_code=body.code
            )
            acc.email_verified_at = datetime.now(timezone.utc)
            self.db.commit()
        return {
            'emailVerified': True,
            'user': self.serialize_user(user),
            'messageVi': 'Đã xác thực hộp thư Gmail thành công!',
        }

    def request_password_reset(self, body: ForgotPasswordRequest) -> dict[str, Any]:
        email = normalize_email(body.email)
        ok_email, err_code, err_msg = validate_real_email_vi(email)
        if not ok_email:
            raise AppError(422, err_code or 'INVALID_EMAIL', err_msg or 'Vui lòng nhập email hợp lệ.')
        acc = self.repo.get_account_by_email(email)
        if acc is None:
            raise AppError(
                404,
                'EMAIL_NOT_REGISTERED',
                'Chưa tìm thấy tài khoản nào đăng ký bằng email này.',
            )
        return self._issue_and_send_otp(email=email, purpose='reset_password')

    def reset_password_with_code(self, body: ResetPasswordRequest) -> dict[str, Any]:
        email = normalize_email(body.email)
        ok_pw, pw_msg = validate_password_strength(body.new_password)
        if not ok_pw:
            raise AppError(422, 'WEAK_PASSWORD', pw_msg or 'Mật khẩu mới chưa đủ mạnh.')
        acc = self.repo.get_account_by_email(email)
        if acc is None:
            raise AppError(404, 'EMAIL_NOT_REGISTERED', 'Không tìm thấy tài khoản với email này.')
        user = self.repo.get_user_by_id(acc.user_id)
        if user is None:
            raise AppError(404, 'USER_NOT_FOUND', 'Không tìm thấy hồ sơ người dùng.')

        self._verify_and_consume_otp(
            email=email, purpose='reset_password', raw_code=body.code
        )
        acc.password_hash = hash_password(body.new_password)
        if acc.email_verified_at is None:
            acc.email_verified_at = datetime.now(timezone.utc)
        self.db.commit()

        access, refresh = issue_tokens(uid=user.auth_subject, email=email, cfg=self.cfg)
        sess = self._session_payload(user=user, email=email, access=access, refresh=refresh)
        sess['messageVi'] = 'Đã đặt mật khẩu mới thành công!'
        return sess

    def change_password(self, user: User, body: ChangePasswordRequest) -> dict[str, Any]:
        acc = self.repo.get_account_for_user(user.id)
        if acc is None:
            raise AppError(
                400,
                'NO_LOCAL_PASSWORD',
                'Tài khoản này đăng nhập qua Google. Bạn có thể dùng mục Quên mật khẩu để tạo mật khẩu riêng.',
            )
        if not verify_password(body.current_password, acc.password_hash):
            raise AppError(401, 'WRONG_CURRENT_PASSWORD', 'Mật khẩu hiện tại chưa chính xác.')
        ok_pw, pw_msg = validate_password_strength(body.new_password)
        if not ok_pw:
            raise AppError(422, 'WEAK_PASSWORD', pw_msg or 'Mật khẩu mới chưa đủ mạnh.')
        acc.password_hash = hash_password(body.new_password)
        self.db.commit()
        return {'changed': True, 'messageVi': 'Đã cập nhật mật khẩu mới thành công!'}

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
        acc = self.repo.get_account_for_user(user.id)
        auto_otp: dict[str, Any] = {}
        if acc is None or acc.email_verified_at is None:
            try:
                auto_otp = self._issue_and_send_otp(
                    email=email, purpose='verify_email', allow_instant_code=True
                )
            except AppError:
                auto_otp = {'sent': False}

        access, refresh = issue_tokens(uid=user.auth_subject, email=email, cfg=self.cfg)
        sess = self._session_payload(user=user, email=email, access=access, refresh=refresh)
        sess['verificationSent'] = bool(auto_otp.get('sent'))
        sess['emailVerificationSent'] = bool(auto_otp.get('sent'))
        if auto_otp.get('instantVerifyCode'):
            sess['instantVerifyCode'] = auto_otp['instantVerifyCode']
        if auto_otp.get('devPreviewCode'):
            sess['devPreviewCode'] = auto_otp['devPreviewCode']
        return sess

    def _load_personalization(self, user_id: str) -> dict[str, Any]:
        doc = self.db.scalar(
            select(EvolvingFirestoreDoc).where(
                EvolvingFirestoreDoc.collection_name == 'user_personalization',
                EvolvingFirestoreDoc.doc_id == user_id,
            )
        )
        if doc is not None and isinstance(doc.payload_json, dict):
            return doc.payload_json
        return {}

    def serialize_user(self, user: User) -> dict[str, Any]:
        wallet = self.repo.get_or_init_wallet(user.id)
        acc = self.repo.get_account_for_user(user.id)
        p_doc = self._load_personalization(user.id)
        email = acc.email if acc is not None else ''
        verified = bool(acc is not None and acc.email_verified_at is not None)
        raw_av = str(p_doc.get('avatarId') or 'avatar_sunrise').strip()
        norm_av = raw_av if raw_av.startswith('avatar_') else f'avatar_{raw_av}'
        self.db.commit()
        return {
            'userId': user.id,
            'uid': user.auth_subject,
            'email': email,
            'emailVerified': verified,
            'alias': user.alias,
            'avatarId': norm_av,
            'customAvatarUrl': str(p_doc.get('customAvatarUrl') or ''),
            'cafeHeroId': str(p_doc.get('cafeHeroId') or 'an-nhien'),
            'studyLevel': str(p_doc.get('studyLevel') or 'basic'),
            'goalLabel': user.goal_label or str(p_doc.get('goalLabel') or ''),
            'confirmedPlan': p_doc.get('confirmedPlan'),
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
        user_wire = self.serialize_user(user)
        user_wire['email'] = email
        return {
            'user': user_wire,
            'idToken': access,
            'refreshToken': refresh,
        }
