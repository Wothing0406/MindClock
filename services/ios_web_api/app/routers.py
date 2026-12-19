from __future__ import annotations

import re
from typing import Any, Callable

from fastapi import APIRouter, Depends, Header, Query, Request, Response, WebSocket, WebSocketDisconnect
from fastapi.responses import JSONResponse, RedirectResponse
from sqlalchemy.orm import Session

from app.config import IosWebApiSettings
from app.db import User
from app.envelope import AppError, ok_envelope
from app.realtime import RealtimeHub
from app.schemas import (
    AlarmIosStatusBody,
    AlarmUpsertBody,
    ChallengeSubmitBody,
    ChangePasswordRequest,
    EmailVerifyCodeRequest,
    FocusShiftStartBody,
    FocusShiftSubmitBody,
    ForgotPasswordRequest,
    GoogleAuthRequest,
    GroupCreateBody,
    GroupInviteRespondBody,
    GroupJoinByCodeBody,
    GroupScheduleAcceptBody,
    GroupScheduleCreateBody,
    HandoffRedeemRequest,
    IcloudShortcutLinkBody,
    LoginRequest,
    MistakeBountyCreateBody,
    MistakeBountyRescueBody,
    RefreshRequest,
    RegisterRequest,
    ResetPasswordRequest,
)
from app.security import ACCESS_COOKIE_NAME, REFRESH_COOKIE_NAME
from app.services.alarm_group_service import AlarmAndGroupService
from app.services.auth_service import AuthService
from app.services.challenge_service import ChallengeService
from app.services.shortcut_bundle_service import (
    VALID_SHORTCUT_KEYS,
    build_all_shortcuts_catalog,
    build_pwa_manifest_shortcuts,
    generate_guest_alarms_ics_feed,
    generate_ios_webclip_mobileconfig_bytes,
    generate_user_alarms_ics_feed,
    get_persisted_icloud_shortcuts,
    save_persisted_icloud_shortcut,
    verify_calendar_feed_token,
)


_SAFE_HOST_RE = re.compile(r'^[A-Za-z0-9.-]+(?::\d{1,5})?$')
_INTERNAL_HOSTS = {'testserver', 'ios-web-api', 'ios-web-api:8010', 'ios-pwa', 'ios-pwa:8080'}


def _resolve_public_base_url(request: Request | None, fallback_url: str) -> str:
    fb = fallback_url.rstrip('/')
    if request is None:
        return fb
    raw_host = (
        request.headers.get('x-forwarded-host') or request.headers.get('host') or ''
    ).split(',')[0].strip()
    if not raw_host or raw_host.lower() in _INTERNAL_HOSTS or not _SAFE_HOST_RE.match(raw_host):
        return fb
    raw_proto = (
        request.headers.get('x-forwarded-proto') or request.url.scheme or 'http'
    ).split(',')[0].strip().lower()
    if raw_host.lower().endswith('.trycloudflare.com'):
        raw_proto = 'https'
    elif raw_proto not in {'http', 'https'}:
        raw_proto = 'https'
    return f'{raw_proto}://{raw_host}'


def _attach_auth_cookies(
    resp: JSONResponse,
    *,
    access_token: str,
    refresh_token: str,
    cfg: IosWebApiSettings,
) -> JSONResponse:
    secure_cookie = cfg.app_env.lower() == 'production'
    resp.set_cookie(
        key=ACCESS_COOKIE_NAME,
        value=access_token,
        max_age=cfg.local_auth_access_ttl_seconds,
        httponly=True,
        samesite='lax',
        secure=secure_cookie,
        path='/',
    )
    resp.set_cookie(
        key=REFRESH_COOKIE_NAME,
        value=refresh_token,
        max_age=cfg.local_auth_refresh_ttl_seconds,
        httponly=True,
        samesite='lax',
        secure=secure_cookie,
        path='/',
    )
    return resp


def build_api_router(
    *,
    get_db: Callable[..., Any],
    cfg: IosWebApiSettings,
    hub: RealtimeHub,
) -> APIRouter:
    router = APIRouter()

    def get_current_user(
        request: Request,
        authorization: str | None = Header(default=None),
        db: Session = Depends(get_db),
    ) -> User:
        raw_token = ''
        if authorization and authorization.lower().startswith('bearer '):
            raw_token = authorization[7:].strip()
        elif request.cookies.get(ACCESS_COOKIE_NAME):
            raw_token = request.cookies.get(ACCESS_COOKIE_NAME) or ''
        return AuthService(db, cfg).authenticate_token(raw_token)

    @router.get('/api/v1/health')
    async def health(db: Session = Depends(get_db)) -> JSONResponse:
        from sqlalchemy import text as sql_text

        db_ok = True
        try:
            db.execute(sql_text('SELECT 1'))
        except Exception:
            db_ok = False
        redis_status = 'unconfigured'
        if cfg.redis_url.strip():
            try:
                import redis.asyncio as aioredis  # type: ignore

                r_cli = aioredis.from_url(cfg.redis_url.strip(), socket_connect_timeout=1.0, socket_timeout=1.0)
                try:
                    redis_status = 'ok' if await r_cli.ping() else 'error'
                finally:
                    await r_cli.aclose()
            except Exception:
                redis_status = 'error'
        healthy = db_ok and redis_status != 'error'
        return ok_envelope(
            {
                'status': 'ok' if healthy else 'degraded',
                'service': 'mindclock-ios-web-api',
                'webBuildId': '2026.12.19-t191',
                'minWebBuildId': '2026.12.19-t191',
                'forceWebUpdate': True,
                'db': 'ok' if db_ok else 'error',
                'redis': redis_status,
            }
        )

    @router.get('/api/v1/app-version')
    def app_version(request: Request) -> JSONResponse:
        pub = _resolve_public_base_url(request, cfg.ios_web_public_url)
        return ok_envelope(
            {
                'webBuildId': '2026.12.19-t191',
                'minWebBuildId': '2026.12.19-t191',
                'forceWebUpdate': True,
                'backupRequiredBeforeUpdate': True,
                'androidVersionName': '0.2.0',
                'androidVersionCode': 2,
                'minAndroidVersionCode': 2,
                'apkDownloadUrl': f'{pub}/download/mindclock-android.apk',
                'downloadPageUrl': f'{pub}/download',
                'releaseNotesVi': (
                    'Bản cập nhật quan trọng: thêm kho Ma trận đề cương, Chặng học nhóm 70/30, '
                    '12 Boss môn học, hình vẽ 3 pha/pH, Biên lai ca học pixel và tự đề cử môn theo ngày. '
                    'Dữ liệu học tập của bạn được sao lưu tự động trước khi tải bản mới.'
                ),
            }
        )

    @router.get('/api/v1/pwa/manifest.webmanifest')
    def dynamic_pwa_manifest(ht: str = Query(default='', max_length=256)) -> JSONResponse:
        # Manifest động giữ mã handoff 1 lần khi Thêm ra Màn hình chính iPhone
        start_url = f'/?handoff={ht.strip()}' if ht.strip() else '/'
        manifest = {
            'name': 'MindClock',
            'short_name': 'MindClock',
            'description': 'Hẹn giờ học nhóm & đánh thức buổi sáng trên iPhone',
            'lang': 'vi-VN',
            'start_url': start_url,
            'scope': '/',
            'display': 'standalone',
            'orientation': 'any',
            'background_color': '#0A172B',
            'theme_color': '#126F73',
            'icons': [
                {
                    'src': '/apple-touch-icon.png?v=173',
                    'sizes': '180x180',
                    'type': 'image/png',
                    'purpose': 'any',
                },
                {
                    'src': '/icons/icon-192.png?v=173',
                    'sizes': '192x192',
                    'type': 'image/png',
                    'purpose': 'any',
                },
                {
                    'src': '/icons/icon-512.png?v=173',
                    'sizes': '512x512',
                    'type': 'image/png',
                    'purpose': 'any',
                },
                {
                    'src': '/icons/icon-512.png?v=173',
                    'sizes': '512x512',
                    'type': 'image/png',
                    'purpose': 'maskable',
                },
            ],
            'shortcuts': build_pwa_manifest_shortcuts(),
        }
        return JSONResponse(
            content=manifest,
            media_type='application/manifest+json',
            headers={'Cache-Control': 'no-store'},
        )

    @router.get('/api/v1/auth/providers')
    def auth_providers(db: Session = Depends(get_db)) -> JSONResponse:
        return ok_envelope(AuthService(db, cfg).get_providers_info())

    @router.post('/api/v1/auth/register')
    def register(body: RegisterRequest, db: Session = Depends(get_db)) -> JSONResponse:
        res = AuthService(db, cfg).register(body)
        return _attach_auth_cookies(
            ok_envelope(res, status_code=201),
            access_token=res['idToken'],
            refresh_token=res['refreshToken'],
            cfg=cfg,
        )

    @router.post('/api/v1/auth/login')
    def login(body: LoginRequest, db: Session = Depends(get_db)) -> JSONResponse:
        res = AuthService(db, cfg).login(body)
        return _attach_auth_cookies(
            ok_envelope(res),
            access_token=res['idToken'],
            refresh_token=res['refreshToken'],
            cfg=cfg,
        )

    @router.post('/api/v1/auth/google')
    def login_google(body: GoogleAuthRequest, db: Session = Depends(get_db)) -> JSONResponse:
        res = AuthService(db, cfg).login_with_google(body)
        return _attach_auth_cookies(
            ok_envelope(res),
            access_token=res['idToken'],
            refresh_token=res['refreshToken'],
            cfg=cfg,
        )

    @router.post('/api/v1/auth/email/send-verification')
    def send_email_verification(
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        return ok_envelope(AuthService(db, cfg).send_email_verification(user))

    @router.post('/api/v1/auth/email/verify')
    def confirm_email_verification(
        body: EmailVerifyCodeRequest,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        return ok_envelope(AuthService(db, cfg).confirm_email_verification(user, body))

    @router.post('/api/v1/auth/password/forgot')
    def forgot_password(body: ForgotPasswordRequest, db: Session = Depends(get_db)) -> JSONResponse:
        return ok_envelope(AuthService(db, cfg).request_password_reset(body))

    @router.post('/api/v1/auth/password/change')
    def change_password(
        body: ChangePasswordRequest,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        return ok_envelope(AuthService(db, cfg).change_password(user, body))

    @router.post('/api/v1/auth/password/reset')
    def reset_password(body: ResetPasswordRequest, db: Session = Depends(get_db)) -> JSONResponse:
        res = AuthService(db, cfg).reset_password_with_code(body)
        return _attach_auth_cookies(
            ok_envelope(res),
            access_token=res['idToken'],
            refresh_token=res['refreshToken'],
            cfg=cfg,
        )

    @router.post('/api/v1/auth/refresh')
    def refresh(
        request: Request,
        body: RefreshRequest,
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        raw_rt = body.refresh_token or (request.cookies.get(REFRESH_COOKIE_NAME) or '')
        res = AuthService(db, cfg).refresh(raw_rt)
        return _attach_auth_cookies(
            ok_envelope(res),
            access_token=res['idToken'],
            refresh_token=res['refreshToken'],
            cfg=cfg,
        )

    @router.post('/api/v1/auth/logout')
    def logout() -> JSONResponse:
        resp = ok_envelope({'loggedOut': True})
        resp.delete_cookie(ACCESS_COOKIE_NAME, path='/')
        resp.delete_cookie(REFRESH_COOKIE_NAME, path='/')
        return resp

    @router.get('/api/v1/auth/me')
    def me(
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        return ok_envelope({'user': AuthService(db, cfg).serialize_user(user)})

    @router.post('/api/v1/auth/handoff')
    def create_handoff(
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        return ok_envelope(AuthService(db, cfg).create_safari_handoff(user), status_code=201)

    @router.post('/api/v1/auth/handoff/redeem')
    def redeem_handoff(
        body: HandoffRedeemRequest,
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        res = AuthService(db, cfg).redeem_safari_handoff(body)
        return _attach_auth_cookies(
            ok_envelope(res),
            access_token=res['idToken'],
            refresh_token=res['refreshToken'],
            cfg=cfg,
        )

    @router.get('/api/v1/hub')
    def get_hub(
        request: Request,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        pub = _resolve_public_base_url(request, cfg.ios_web_public_url)
        return ok_envelope(AlarmAndGroupService(db, cfg, hub, public_base_url=pub).get_full_hub(user))

    @router.get('/api/v1/shortcuts/catalog')
    def get_shortcuts_catalog(
        request: Request,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        pub = _resolve_public_base_url(request, cfg.ios_web_public_url)
        return ok_envelope(
            build_all_shortcuts_catalog(cfg=cfg, public_base_url=pub, user_id=user.id, db=db)
        )

    @router.get('/api/v1/shortcuts/icloud-link')
    def get_icloud_shortcut_links(
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        links = get_persisted_icloud_shortcuts(db, cfg)
        return ok_envelope(
            {
                'icloudUrl': links.get('alarm_sync', ''),
                'links': links,
            }
        )

    @router.post('/api/v1/shortcuts/icloud-link')
    def update_icloud_shortcut_link(
        body: IcloudShortcutLinkBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        from app.repositories.auth_repository import AuthRepository

        is_dev = cfg.app_env.lower() in {'development', 'test', 'local'}
        user_email = (AuthRepository(db).get_email_for_user(user.id) or '').strip().lower()
        if not is_dev and not user_email.endswith('@mindclock.online'):
            raise AppError(
                403,
                'ADMIN_REQUIRED',
                'Chỉ quản trị viên mới được phép thay đổi liên kết Phím tắt hệ thống.',
            )
        clean_url = (body.icloud_url or '').strip()
        if clean_url and not clean_url.startswith('https://www.icloud.com/shortcuts/'):
            raise AppError(
                422,
                'INVALID_ICLOUD_SHORTCUT_URL',
                'Liên kết Phím tắt iCloud phải bắt đầu bằng https://www.icloud.com/shortcuts/.',
            )
        links = save_persisted_icloud_shortcut(
            db,
            cfg,
            icloud_url=clean_url,
            shortcut_key=body.shortcut_key,
        )
        return ok_envelope(
            {
                'icloudUrl': links.get('alarm_sync', ''),
                'links': links,
                'messageVi': 'Đã lưu liên kết Phím tắt iCloud mở trực tiếp 1 chạm.',
            }
        )

    @router.get('/api/v1/shortcuts/mindclock.mobileconfig')
    def download_ios_webclip_mobileconfig(
        request: Request,
    ) -> Response:
        pub = _resolve_public_base_url(request, cfg.ios_web_public_url)
        xml_bytes = generate_ios_webclip_mobileconfig_bytes(public_base_url=pub)
        return Response(
            content=xml_bytes,
            media_type='application/x-apple-aspen-config',
            headers={'Content-Disposition': 'inline; filename="MindClock-iOS.mobileconfig"'},
        )

    @router.get('/api/v1/shortcuts/file/{shortcut_key}.shortcut')
    def download_shortcut_bundle_file(
        shortcut_key: str,
        request: Request,
        db: Session = Depends(get_db),
    ) -> Response:
        key = (shortcut_key or '').strip().lower()
        if key not in VALID_SHORTCUT_KEYS:
            raise AppError(404, 'SHORTCUT_NOT_FOUND', 'Không tìm thấy mẫu phím tắt này.')
        pub = _resolve_public_base_url(request, cfg.ios_web_public_url)
        links = get_persisted_icloud_shortcuts(db, cfg)
        signed_icloud_url = links.get(key) or links.get('alarm_sync') or ''
        if signed_icloud_url:
            return RedirectResponse(url=signed_icloud_url, status_code=302)
        return RedirectResponse(
            url=f'{pub}/api/v1/shortcuts/mindclock.mobileconfig',
            status_code=302,
        )

    @router.get('/api/v1/shortcuts/alarms-feed.ics')
    def download_all_alarms_ics_feed(
        token: str = Query(default=''),
        alarms: str = Query(default='', max_length=1024),
        request: Request = None,
        authorization: str | None = Header(default=None),
        db: Session = Depends(get_db),
    ) -> Response:
        pub = _resolve_public_base_url(request, cfg.ios_web_public_url)
        user: User | None = None
        uid = verify_calendar_feed_token(token, cfg.local_auth_jwt_secret)
        if uid:
            user = db.get(User, uid)
        if user is None:
            raw_tok = token.strip()
            if not raw_tok and authorization and authorization.lower().startswith('bearer '):
                raw_tok = authorization[7:].strip()
            elif not raw_tok and request is not None and request.cookies.get(ACCESS_COOKIE_NAME):
                raw_tok = request.cookies.get(ACCESS_COOKIE_NAME) or ''
            if raw_tok:
                try:
                    user = AuthService(db, cfg).authenticate_token(raw_tok)
                except AppError:
                    user = None

        svc = AlarmAndGroupService(db, cfg, hub, public_base_url=pub)
        if user is not None:
            ics_body = generate_user_alarms_ics_feed(
                db=db,
                user=user,
                public_base_url=pub,
                today_ymd=svc.today_local_date(user.time_zone),
            )
        else:
            ics_body = generate_guest_alarms_ics_feed(
                public_base_url=pub,
                today_ymd=svc.today_local_date('Asia/Ho_Chi_Minh'),
                raw_alarms=alarms,
            )
        return Response(
            content=ics_body,
            media_type='text/calendar; charset=utf-8',
            headers={'Content-Disposition': 'inline; filename="mindclock-alarms.ics"'},
        )

    @router.post('/api/v1/alarms')
    async def create_alarm(
        request: Request,
        body: AlarmUpsertBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> JSONResponse:
        pub = _resolve_public_base_url(request, cfg.ios_web_public_url)
        data = await AlarmAndGroupService(db, cfg, hub, public_base_url=pub).create_alarm(
            user, body, idempotency_key=idempotency_key
        )
        return ok_envelope(data, status_code=201)

    @router.patch('/api/v1/alarms/{alarm_id}')
    async def update_alarm(
        request: Request,
        alarm_id: str,
        body: AlarmUpsertBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        pub = _resolve_public_base_url(request, cfg.ios_web_public_url)
        data = await AlarmAndGroupService(db, cfg, hub, public_base_url=pub).update_alarm(
            user, alarm_id, body
        )
        return ok_envelope(data)

    @router.delete('/api/v1/alarms/{alarm_id}')
    async def delete_alarm(
        alarm_id: str,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        data = await AlarmAndGroupService(db, cfg, hub).delete_alarm(user, alarm_id)
        return ok_envelope(data)

    @router.post('/api/v1/alarms/{alarm_id}/ios-status')
    async def update_alarm_ios_status(
        request: Request,
        alarm_id: str,
        body: AlarmIosStatusBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        pub = _resolve_public_base_url(request, cfg.ios_web_public_url)
        data = await AlarmAndGroupService(db, cfg, hub, public_base_url=pub).set_alarm_ios_status(
            user, alarm_id, body
        )
        return ok_envelope(data)

    @router.get('/api/v1/alarms/{alarm_id}/calendar.ics')
    def download_alarm_ics(
        alarm_id: str,
        token: str = Query(default=''),
        request: Request = None,
        authorization: str | None = Header(default=None),
        db: Session = Depends(get_db),
    ) -> Response:
        raw_tok = token.strip()
        if not raw_tok and authorization and authorization.lower().startswith('bearer '):
            raw_tok = authorization[7:].strip()
        elif not raw_tok and request is not None and request.cookies.get(ACCESS_COOKIE_NAME):
            raw_tok = request.cookies.get(ACCESS_COOKIE_NAME) or ''
        user = AuthService(db, cfg).authenticate_token(raw_tok)
        pub = _resolve_public_base_url(request, cfg.ios_web_public_url)
        ics_body, filename = AlarmAndGroupService(db, cfg, hub, public_base_url=pub).export_alarm_ics(
            user, alarm_id
        )
        return Response(
            content=ics_body,
            media_type='text/calendar; charset=utf-8',
            headers={'Content-Disposition': f'inline; filename="{filename}"'},
        )

    @router.post('/api/v1/groups')
    async def create_group(
        body: GroupCreateBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        data = await AlarmAndGroupService(db, cfg, hub).create_group(user, body)
        return ok_envelope(data, status_code=201)

    @router.post('/api/v1/groups/join-code')
    async def join_group_by_code(
        body: GroupJoinByCodeBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        data = await AlarmAndGroupService(db, cfg, hub).join_group_by_code(user, body)
        return ok_envelope(data)

    @router.post('/api/v1/group-invites/{invite_id}/respond')
    async def respond_group_invite(
        invite_id: str,
        body: GroupInviteRespondBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        data = await AlarmAndGroupService(db, cfg, hub).respond_group_invite(user, invite_id, body)
        return ok_envelope(data)

    @router.post('/api/v1/groups/{group_id}/schedules')
    async def create_group_schedule(
        request: Request,
        group_id: str,
        body: GroupScheduleCreateBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        pub = _resolve_public_base_url(request, cfg.ios_web_public_url)
        data = await AlarmAndGroupService(db, cfg, hub, public_base_url=pub).create_group_schedule(
            user, group_id, body
        )
        return ok_envelope(data, status_code=201)

    @router.post('/api/v1/group-schedules/{schedule_id}/accept')
    async def accept_group_schedule(
        request: Request,
        schedule_id: str,
        body: GroupScheduleAcceptBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        pub = _resolve_public_base_url(request, cfg.ios_web_public_url)
        data = await AlarmAndGroupService(db, cfg, hub, public_base_url=pub).accept_group_schedule(
            user, schedule_id, body
        )
        return ok_envelope(data)

    @router.post('/api/v1/groups/{group_id}/bounties')
    async def create_group_bounty(
        group_id: str,
        body: MistakeBountyCreateBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        data = await AlarmAndGroupService(db, cfg, hub).create_mistake_bounty(
            user, group_id, body
        )
        return ok_envelope(data, status_code=201)

    @router.post('/api/v1/groups/{group_id}/bounties/{bounty_id}/rescue')
    async def rescue_group_bounty(
        group_id: str,
        bounty_id: str,
        body: MistakeBountyRescueBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        data = await AlarmAndGroupService(db, cfg, hub).rescue_mistake_bounty(
            user, group_id, bounty_id, body
        )
        return ok_envelope(data)

    @router.get('/api/v1/groups/wakeup-feed')
    def list_wakeup_feed(
        cursor: str | None = Query(default=None),
        limit: int = Query(default=15, ge=1, le=50),
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        return ok_envelope(
            AlarmAndGroupService(db, cfg, hub).list_wakeup_feed(user, cursor=cursor, limit=limit)
        )

    @router.get('/api/v1/challenges/wake')
    def get_wake_challenge(
        alarm_id: str = Query(default='morning_default', alias='alarmId'),
        subject_code: str | None = Query(default=None, alias='subjectCode'),
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        return ok_envelope(
            ChallengeService(db, cfg, hub).get_wake_challenge(
                user, alarm_id=alarm_id, subject_code=subject_code
            )
        )

    @router.get('/api/v1/challenges/offline-deck')
    def get_offline_deck(
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        return ok_envelope(ChallengeService(db, cfg, hub).get_offline_deck(user))

    @router.post('/api/v1/challenges/submit')
    async def submit_challenge(
        body: ChallengeSubmitBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> JSONResponse:
        data = await ChallengeService(db, cfg, hub).submit_challenge(
            user, body, idempotency_key=idempotency_key
        )
        return ok_envelope(data)

    @router.post('/api/v1/focus-shifts/start')
    async def start_focus_shift(
        body: FocusShiftStartBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        data = await ChallengeService(db, cfg, hub).start_focus_shift(user, body)
        return ok_envelope(data, status_code=201)

    @router.post('/api/v1/focus-shifts/{shift_id}/open-checkout')
    def open_focus_shift_checkout(
        shift_id: str,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        data = ChallengeService(db, cfg, hub).open_focus_shift_checkout(user, shift_id)
        return ok_envelope(data)

    @router.post('/api/v1/focus-shifts/{shift_id}/submit')
    async def submit_focus_shift_checkout(
        shift_id: str,
        body: FocusShiftSubmitBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> JSONResponse:
        data = await ChallengeService(db, cfg, hub).submit_focus_shift_checkout(
            user, shift_id, body, idempotency_key=idempotency_key
        )
        return ok_envelope(data)

    @router.websocket('/ws/realtime')
    async def realtime_ws(
        websocket: WebSocket,
        token: str = Query(default=''),
        db: Session = Depends(get_db),
    ) -> None:
        raw_tok = token.strip() or (websocket.cookies.get(ACCESS_COOKIE_NAME) or '')
        try:
            user = AuthService(db, cfg).authenticate_token(raw_tok)
        except AppError:
            await websocket.close(code=4401)
            return

        await hub.register(user.id, websocket)
        try:
            await websocket.send_json(
                {
                    'event': 'connected',
                    'data': {'userId': user.id, 'alias': user.alias},
                }
            )
            while True:
                msg = await websocket.receive_text()
                if msg.strip().lower() == 'ping':
                    await websocket.send_json({'event': 'pong'})
        except WebSocketDisconnect:
            pass
        except Exception:
            pass
        finally:
            hub.unregister(user.id, websocket)

    return router
