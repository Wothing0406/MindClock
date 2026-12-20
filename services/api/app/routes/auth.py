from __future__ import annotations

from datetime import datetime, timedelta, timezone
from email.message import EmailMessage
import hashlib
import json
import logging
import secrets
import smtplib
import urllib.error
import urllib.request
import uuid
from typing import Any, Callable

from fastapi import APIRouter, Depends, Header, HTTPException, status
from pydantic import BaseModel, Field
from jwt.exceptions import ExpiredSignatureError, InvalidTokenError
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.auth.local_auth import (
    decode_local_auth_token,
    hash_password,
    is_strong_password,
    issue_auth_tokens,
    normalize_email,
    validate_real_email,
    verify_password,
)
from app.auth.verify_token import verify_google_id_token
from app.config import Settings, get_settings
from app.db.models import EmailOtpCode, LocalAuthAccount, User
from app.schemas import (
    AuthGoogleRequest,
    AuthLoginRequest,
    AuthRefreshRequest,
    AuthRegisterRequest,
)


logger = logging.getLogger(__name__)


def _auth_error(status_code: int, code: str, message: str) -> HTTPException:
    return HTTPException(
        status_code=status_code,
        detail={
            'error': {
                'code': code,
                'message': message,
                'requestId': f'req_{uuid.uuid4().hex[:12]}',
                'retryable': False,
            }
        },
    )


class _EmailSendVerifyBody(BaseModel):
    email: str = Field(min_length=5, max_length=254)


class _EmailVerifyOtpBody(BaseModel):
    email: str = Field(default='', max_length=254)
    code: str = Field(min_length=6, max_length=12)


class _PasswordResetOtpBody(BaseModel):
    email: str = Field(min_length=5, max_length=254)
    code: str = Field(min_length=6, max_length=12)
    new_password: str = Field(alias='newPassword', min_length=8, max_length=128)

    model_config = {'populate_by_name': True}


def _sha256_hex(raw: str) -> str:
    return hashlib.sha256(raw.encode('utf-8')).hexdigest()


def _try_firebase_password_signin(
    *, email: str, password: str, settings: Settings
) -> dict[str, str] | None:
    api_key = settings.firebase_web_api_key.get_secret_value().strip()
    if not api_key:
        return None
    endpoint = (
        'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key='
        + urllib.request.quote(api_key, safe='')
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


def _normalize_smtp_password(smtp_host: str, raw_password: str) -> str:
    pw = raw_password.strip()
    compact = pw.replace(' ', '')
    if 'gmail.com' in smtp_host.lower() or (' ' in pw and len(compact) == 16):
        return compact
    return pw


def _format_sender_address(explicit_from: str, smtp_user: str) -> str:
    if explicit_from:
        return explicit_from
    if smtp_user:
        return smtp_user if '<' in smtp_user else f'MindClock <{smtp_user}>'
    return 'MindClock <noreply@mindclock.online>'


def _send_smtp_message(
    *,
    smtp_host: str,
    smtp_port: int,
    smtp_user: str,
    smtp_password: str,
    msg: EmailMessage,
) -> None:
    clean_host = smtp_host.strip() or 'smtp.gmail.com'
    clean_port = int(smtp_port or 587)
    clean_pw = _normalize_smtp_password(clean_host, smtp_password)
    if clean_port == 465:
        with smtplib.SMTP_SSL(clean_host, clean_port, timeout=12) as client:
            client.ehlo()
            client.login(smtp_user, clean_pw)
            client.send_message(msg)
    else:
        with smtplib.SMTP(clean_host, clean_port, timeout=12) as client:
            client.ehlo()
            client.starttls()
            client.ehlo()
            client.login(smtp_user, clean_pw)
            client.send_message(msg)


def _send_otp_mail(*, recipient_email: str, code: str, purpose: str, settings: Settings) -> bool:
    is_reset = purpose == 'reset_password'
    subject = (
        f'Mã đặt lại mật khẩu MindClock: {code}'
        if is_reset
        else f'Mã xác nhận hộp thư MindClock: {code}'
    )
    action_vi = 'đặt lại mật khẩu mới' if is_reset else 'xác nhận địa chỉ email'
    text_body = (
        f'Chào bạn,\n\nMã 6 số để {action_vi} trên MindClock là: {code}\n'
        f'Mã có hiệu lực trong 10 phút.\n\nMindClock'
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
    smtp_user = settings.smtp_user.strip()
    from_addr = _format_sender_address(
        settings.resend_from_email.strip() or settings.smtp_from_email.strip(),
        smtp_user,
    )
    resend_key = settings.resend_api_key.get_secret_value().strip()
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
            raise _auth_error(502, 'EMAIL_SEND_FAILED', 'Chưa gửi được mã về hộp thư lúc này.')

    smtp_pw = settings.smtp_password.get_secret_value().strip()
    if smtp_user and smtp_pw:
        msg = EmailMessage()
        msg['Subject'] = subject
        msg['From'] = from_addr
        msg['To'] = recipient_email
        msg.set_content(text_body)
        msg.add_alternative(html_body, subtype='html')
        try:
            _send_smtp_message(
                smtp_host=settings.smtp_host,
                smtp_port=settings.smtp_port,
                smtp_user=smtp_user,
                smtp_password=smtp_pw,
                msg=msg,
            )
            return True
        except Exception as exc:
            logger.warning(
                'OTP email delivery via SMTP %s:%s failed: %s',
                settings.smtp_host,
                settings.smtp_port,
                type(exc).__name__,
            )
            raise _auth_error(502, 'EMAIL_SEND_FAILED', 'Không kết nối được hộp thư gửi mã.')

    if settings.app_env.lower() in {'development', 'test', 'local'}:
        return False
    raise _auth_error(
        503,
        'MAILER_NOT_CONFIGURED',
        'Máy chủ chưa bật hộp thư gửi mã tự động.',
    )


def create_auth_router(*, get_db: Callable[..., Any]) -> APIRouter:
    router = APIRouter(prefix='/v1/auth', tags=['auth'])

    @router.get('/providers')
    def auth_providers(settings: Settings = Depends(get_settings)) -> dict[str, Any]:
        client_ids = settings.google_client_ids_list
        return {
            'googleEnabled': bool(client_ids),
            'googleClientId': client_ids[0] if client_ids else '',
            'firebaseProjectId': (settings.firebase_project_id or '').strip(),
            'blockDisposableEmail': True,
            'dnsMxChecked': bool(settings.email_verify_dns_mx and settings.app_env.lower() != 'test'),
        }

    @router.post('/register')
    def register_account(
        payload: AuthRegisterRequest,
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        if not settings.local_auth_enabled:
            raise _auth_error(
                status.HTTP_403_FORBIDDEN,
                'AUTH_DISABLED',
                'Đăng ký tài khoản đang tạm tắt.',
            )
        email = normalize_email(payload.email)
        ok_email, email_code, email_msg = validate_real_email(email, settings=settings)
        if not ok_email:
            raise _auth_error(
                status.HTTP_422_UNPROCESSABLE_ENTITY,
                email_code or 'INVALID_EMAIL',
                email_msg or 'Vui lòng nhập email hợp lệ.',
            )
        ok, pw_msg = is_strong_password(payload.password)
        if not ok:
            raise _auth_error(
                status.HTTP_422_UNPROCESSABLE_ENTITY,
                'WEAK_PASSWORD',
                pw_msg or 'Mật khẩu chưa đạt chuẩn mạnh.',
            )

        existing = db.scalar(select(LocalAuthAccount).where(LocalAuthAccount.email == email))
        if existing is not None:
            raise _auth_error(
                status.HTTP_409_CONFLICT,
                'EMAIL_EXISTS',
                'Email này đã có tài khoản. Vui lòng chuyển sang Đăng nhập.',
            )

        uid = f'loc_{uuid.uuid4().hex[:20]}'
        clean_alias = (payload.alias or '').strip() or email.split('@', 1)[0][:32]
        user = User(
            auth_subject=uid,
            alias=clean_alias,
            grade_band='Lớp 11',
            selected_subjects_json=['TOAN', 'NGU_VAN', 'TIENG_ANH'],
        )
        db.add(user)
        db.flush()

        account = LocalAuthAccount(
            user_id=user.id,
            email=email,
            password_hash=hash_password(payload.password),
        )
        db.add(account)
        try:
            db.commit()
        except IntegrityError:
            db.rollback()
            raise _auth_error(
                status.HTTP_409_CONFLICT,
                'EMAIL_EXISTS',
                'Email này đã có tài khoản. Vui lòng chuyển sang Đăng nhập.',
            )

        auto_otp: dict[str, Any] = {}
        try:
            auto_otp = _issue_otp_row(
                db, settings, email, 'verify_email', allow_instant_code=True
            )
        except HTTPException:
            auto_otp = {'sent': False}

        access_token, refresh_token = issue_auth_tokens(
            uid=uid,
            email=email,
            settings=settings,
        )
        res_payload: dict[str, Any] = {
            'uid': uid,
            'email': email,
            'alias': user.alias,
            'idToken': access_token,
            'refreshToken': refresh_token,
            'emailVerified': False,
            'verificationSent': bool(auto_otp.get('sent')),
            'provider': 'backend_postgres',
            'isNewUser': True,
        }
        if auto_otp.get('instantVerifyCode'):
            res_payload['instantVerifyCode'] = auto_otp['instantVerifyCode']
        if auto_otp.get('devPreviewCode'):
            res_payload['devPreviewCode'] = auto_otp['devPreviewCode']
        return res_payload

    @router.post('/login')
    def login_account(
        payload: AuthLoginRequest,
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        if not settings.local_auth_enabled:
            raise _auth_error(
                status.HTTP_403_FORBIDDEN,
                'AUTH_DISABLED',
                'Đăng nhập tài khoản đang tạm tắt.',
            )
        email = normalize_email(payload.email)
        account = db.scalar(select(LocalAuthAccount).where(LocalAuthAccount.email == email))
        if account is None or not verify_password(payload.password, account.password_hash):
            fb_info = _try_firebase_password_signin(
                email=email, password=payload.password, settings=settings
            )
            if fb_info is not None:
                user = db.scalar(select(User).where(User.auth_subject == fb_info['uid']))
                if user is None:
                    alias = fb_info['displayName'][:32] or email.split('@', 1)[0][:32]
                    user = User(
                        auth_subject=fb_info['uid'],
                        alias=alias,
                        grade_band='Lớp 12',
                        selected_subjects_json=['TOAN', 'VAT_LY', 'HOA_HOC'],
                    )
                    db.add(user)
                    db.flush()
                if account is None:
                    account = LocalAuthAccount(
                        user_id=user.id,
                        email=email,
                        password_hash=hash_password(payload.password),
                    )
                    db.add(account)
                else:
                    account.password_hash = hash_password(payload.password)
                db.commit()
            else:
                raise _auth_error(
                    status.HTTP_401_UNAUTHORIZED,
                    'INVALID_LOGIN_CREDENTIALS',
                    'Email hoặc mật khẩu chưa đúng.',
                )
        user = db.get(User, account.user_id)
        if user is None:
            raise _auth_error(
                status.HTTP_401_UNAUTHORIZED,
                'INVALID_LOGIN_CREDENTIALS',
                'Tài khoản không tồn tại hoặc đã bị xóa.',
            )

        access_token, refresh_token = issue_auth_tokens(
            uid=user.auth_subject,
            email=account.email,
            settings=settings,
        )
        return {
            'uid': user.auth_subject,
            'email': account.email,
            'alias': user.alias,
            'idToken': access_token,
            'refreshToken': refresh_token,
            'emailVerified': bool(account.email_verified_at is not None),
            'provider': 'backend_postgres',
            'isNewUser': False,
        }

    @router.post('/refresh')
    def refresh_account_token(
        payload: AuthRefreshRequest,
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        if not settings.local_auth_enabled:
            raise _auth_error(
                status.HTTP_403_FORBIDDEN,
                'AUTH_DISABLED',
                'Làm mới phiên đăng nhập đang tạm tắt.',
            )
        try:
            decoded = decode_local_auth_token(
                payload.refresh_token,
                settings,
                expected_type='refresh',
            )
        except ExpiredSignatureError:
            raise _auth_error(
                status.HTTP_401_UNAUTHORIZED,
                'TOKEN_EXPIRED',
                'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
            )
        except InvalidTokenError:
            raise _auth_error(
                status.HTTP_401_UNAUTHORIZED,
                'INVALID_REFRESH_TOKEN',
                'Phiên đăng nhập không hợp lệ, vui lòng đăng nhập lại.',
            )

        uid = str(decoded.get('sub', '')).strip()
        user = db.scalar(select(User).where(User.auth_subject == uid))
        account = (
            db.scalar(select(LocalAuthAccount).where(LocalAuthAccount.user_id == user.id))
            if user is not None
            else None
        )
        if user is None or account is None:
            raise _auth_error(
                status.HTTP_401_UNAUTHORIZED,
                'INVALID_REFRESH_TOKEN',
                'Tài khoản không còn tồn tại.',
            )

        access_token, new_refresh = issue_auth_tokens(
            uid=user.auth_subject,
            email=account.email,
            settings=settings,
        )
        return {
            'uid': user.auth_subject,
            'idToken': access_token,
            'refreshToken': new_refresh,
            'email': account.email,
        }

    @router.post('/google')
    def login_with_google(
        payload: AuthGoogleRequest,
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        if not settings.local_auth_enabled:
            raise _auth_error(
                status.HTTP_403_FORBIDDEN,
                'AUTH_DISABLED',
                'Đăng nhập Google đang tạm tắt.',
            )
        verified = verify_google_id_token(payload.id_token, settings)
        email = normalize_email(verified['email'])
        ok_email, email_code, email_msg = validate_real_email(
            email, settings=settings, check_dns_mx=False
        )
        if not ok_email:
            raise _auth_error(
                status.HTTP_422_UNPROCESSABLE_ENTITY,
                email_code or 'INVALID_EMAIL',
                email_msg or 'Email Google không hợp lệ.',
            )

        account = db.scalar(select(LocalAuthAccount).where(LocalAuthAccount.email == email))
        user = db.get(User, account.user_id) if account is not None else None
        is_new_user = False
        if user is not None and account is not None and account.email_verified_at is None:
            # Chặn pre-hijack: tài khoản đăng ký mật khẩu nhưng CHƯA xác thực email phải bị vô hiệu mật khẩu cũ khi chủ thật đăng nhập Google
            account.password_hash = f'google_oauth${verified["sub"][:48]}'
            account.email_verified_at = datetime.now(timezone.utc)
            db.commit()
        if user is None:
            uid = f'goog_{verified["sub"][:20]}' if len(verified['sub']) >= 8 else f'goog_{uuid.uuid4().hex[:20]}'
            existing_user = db.scalar(select(User).where(User.auth_subject == uid))
            if existing_user is not None:
                user = existing_user
            else:
                is_new_user = True
                clean_alias = (
                    (payload.alias or '').strip()[:32]
                    or verified.get('name', '').strip()[:32]
                    or email.split('@', 1)[0][:32]
                )
                user = User(
                    auth_subject=uid,
                    alias=clean_alias,
                    grade_band='Lớp 11',
                    selected_subjects_json=['TOAN', 'NGU_VAN', 'TIENG_ANH'],
                )
                db.add(user)
                db.flush()
            if account is None:
                account = LocalAuthAccount(
                    user_id=user.id,
                    email=email,
                    password_hash=f'google_oauth${verified["sub"][:48]}',
                    email_verified_at=datetime.now(timezone.utc),
                )
                db.add(account)
            elif account.email_verified_at is None:
                account.password_hash = f'google_oauth${verified["sub"][:48]}'
                account.email_verified_at = datetime.now(timezone.utc)
            try:
                db.commit()
            except IntegrityError:
                db.rollback()
                is_new_user = False
                account = db.scalar(select(LocalAuthAccount).where(LocalAuthAccount.email == email))
                user = db.get(User, account.user_id) if account is not None else None
                if user is None:
                    raise

        access_token, refresh_token = issue_auth_tokens(
            uid=user.auth_subject,
            email=email,
            settings=settings,
        )
        return {
            'uid': user.auth_subject,
            'email': email,
            'alias': user.alias,
            'idToken': access_token,
            'refreshToken': refresh_token,
            'emailVerified': True,
            'provider': 'google',
            'isNewUser': is_new_user,
        }

    def _issue_otp_row(
        db: Session,
        settings: Settings,
        email: str,
        purpose: str,
        *,
        allow_instant_code: bool = False,
    ) -> dict[str, Any]:
        now = datetime.now(timezone.utc)
        recent_rows = list(
            db.scalars(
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
            if (now - created).total_seconds() < 45:
                raise _auth_error(
                    429, 'OTP_COOLDOWN', 'Mã vừa được gửi. Vui lòng đợi ít giây rồi thử lại.'
                )
        code = f'{secrets.randbelow(900000) + 100000}'
        sent = _send_otp_mail(recipient_email=email, code=code, purpose=purpose, settings=settings)
        db.add(
            EmailOtpCode(
                email=email,
                purpose=purpose,
                code_hash=_sha256_hex(code),
                attempts=0,
                expires_at=now + timedelta(minutes=10),
            )
        )
        db.commit()
        out: dict[str, Any] = {
            'sent': True,
            'deliveredByEmail': bool(sent),
            'email': email,
            'expiresInSeconds': 600,
            'messageVi': (
                f'Đã gửi mã 6 số tới hộp thư {email}.'
                if sent
                else f'Đã cấp mã xác thực 6 số cho tài khoản {email}.'
            ),
        }
        is_dev_env = settings.app_env.lower() in {'development', 'test', 'local'}
        if not sent and is_dev_env:
            out['devPreviewCode'] = code
            if allow_instant_code:
                out['instantVerifyCode'] = code
        return out

    def _consume_otp_row(db: Session, email: str, purpose: str, raw_code: str) -> None:
        clean = raw_code.strip().replace(' ', '')
        if len(clean) != 6 or not clean.isdigit():
            raise _auth_error(422, 'INVALID_OTP_FORMAT', 'Mã xác nhận gồm đúng 6 chữ số.')
        row = db.scalar(
            select(EmailOtpCode)
            .where(
                EmailOtpCode.email == email,
                EmailOtpCode.purpose == purpose,
                EmailOtpCode.consumed_at.is_(None),
            )
            .order_by(EmailOtpCode.created_at.desc())
            .limit(1)
        )
        if row is None:
            raise _auth_error(400, 'OTP_NOT_FOUND', 'Chưa có mã xác nhận hoặc mã đã sử dụng.')
        now = datetime.now(timezone.utc)
        exp = row.expires_at if row.expires_at.tzinfo else row.expires_at.replace(tzinfo=timezone.utc)
        if exp <= now:
            raise _auth_error(400, 'OTP_EXPIRED', 'Mã 6 số đã quá hạn 10 phút.')
        if row.attempts >= 5:
            raise _auth_error(429, 'OTP_TOO_MANY_ATTEMPTS', 'Nhập sai quá 5 lần. Hãy yêu cầu mã mới.')
        if row.code_hash != _sha256_hex(clean):
            row.attempts += 1
            db.commit()
            raise _auth_error(400, 'OTP_MISMATCH', f'Mã 6 số chưa đúng (còn {max(0, 5 - row.attempts)} lần thử).')
        row.consumed_at = now
        db.flush()

    @router.post('/password/forgot')
    def forgot_password(
        payload: _EmailSendVerifyBody,
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        email = normalize_email(payload.email)
        account = db.scalar(select(LocalAuthAccount).where(LocalAuthAccount.email == email))
        if account is None:
            raise _auth_error(404, 'EMAIL_NOT_REGISTERED', 'Chưa có tài khoản nào dùng email này.')
        return _issue_otp_row(db, settings, email, 'reset_password')

    @router.post('/password/reset')
    def reset_password(
        payload: _PasswordResetOtpBody,
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        email = normalize_email(payload.email)
        ok_pw, pw_msg = is_strong_password(payload.new_password)
        if not ok_pw:
            raise _auth_error(422, 'WEAK_PASSWORD', pw_msg or 'Mật khẩu mới chưa đủ mạnh.')
        account = db.scalar(select(LocalAuthAccount).where(LocalAuthAccount.email == email))
        user = db.get(User, account.user_id) if account is not None else None
        if account is None or user is None:
            raise _auth_error(404, 'EMAIL_NOT_REGISTERED', 'Không tìm thấy tài khoản với email này.')
        _consume_otp_row(db, email, 'reset_password', payload.code)
        account.password_hash = hash_password(payload.new_password)
        if account.email_verified_at is None:
            account.email_verified_at = datetime.now(timezone.utc)
        db.commit()
        access_token, refresh_token = issue_auth_tokens(
            uid=user.auth_subject, email=email, settings=settings
        )
        return {
            'uid': user.auth_subject,
            'email': email,
            'alias': user.alias,
            'idToken': access_token,
            'refreshToken': refresh_token,
            'emailVerified': True,
            'messageVi': 'Đã đặt lại mật khẩu mới thành công!',
        }

    @router.post('/email/send-verification')
    def send_email_verification(
        authorization: str | None = Header(default=None),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        raw = authorization[7:].strip() if authorization and authorization.lower().startswith('bearer ') else ''
        try:
            decoded = decode_local_auth_token(raw, settings, expected_type='access')
        except Exception:
            raise _auth_error(401, 'UNAUTHORIZED', 'Vui lòng đăng nhập để xác thực email.')
        user = db.scalar(select(User).where(User.auth_subject == str(decoded.get('sub') or '')))
        acc = db.scalar(select(LocalAuthAccount).where(LocalAuthAccount.user_id == user.id)) if user else None
        if acc is None:
            raise _auth_error(404, 'NO_EMAIL', 'Tài khoản chưa gắn email.')
        if acc.email_verified_at is not None:
            return {
                'sent': False,
                'alreadyVerified': True,
                'email': acc.email,
                'messageVi': 'Hộp thư của bạn đã được xác thực.',
            }
        return _issue_otp_row(db, settings, acc.email, 'verify_email', allow_instant_code=True)

    @router.post('/email/verify')
    def confirm_email_verification(
        payload: _EmailVerifyOtpBody,
        authorization: str | None = Header(default=None),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        raw = authorization[7:].strip() if authorization and authorization.lower().startswith('bearer ') else ''
        try:
            decoded = decode_local_auth_token(raw, settings, expected_type='access')
        except Exception:
            raise _auth_error(401, 'UNAUTHORIZED', 'Vui lòng đăng nhập để xác thực email.')
        user = db.scalar(select(User).where(User.auth_subject == str(decoded.get('sub') or '')))
        acc = db.scalar(select(LocalAuthAccount).where(LocalAuthAccount.user_id == user.id)) if user else None
        if acc is None:
            raise _auth_error(404, 'NO_EMAIL', 'Tài khoản chưa gắn email.')
        _consume_otp_row(db, acc.email, 'verify_email', payload.code)
        acc.email_verified_at = datetime.now(timezone.utc)
        db.commit()
        return {'emailVerified': True, 'messageVi': 'Đã xác thực hộp thư Gmail thành công!'}

    return router
