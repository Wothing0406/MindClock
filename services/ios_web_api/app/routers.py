from __future__ import annotations

import re
from typing import Any, Callable

from fastapi import APIRouter, Body, Depends, Header, Query, Request, Response, WebSocket, WebSocketDisconnect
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
from app.services.adaptive_proxy_service import AdaptiveProxyService
from app.services.auth_service import AuthService
from app.services.challenge_service import ChallengeService
from app.services.notification_inbox_service import NotificationInboxService
from pydantic import BaseModel, Field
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


def _load_shared_npc_arbiter():
    """Tải bộ điều phối 4 NPC từ `services/api` qua file path (tránh đụng tên package `app`)."""
    import importlib.util
    from pathlib import Path

    candidate = (
        Path(__file__).resolve().parents[2]
        / 'api'
        / 'app'
        / 'services'
        / 'npc_dialogue_arbiter.py'
    )
    if candidate.is_file():
        import sys

        mod_name = 'mindclock_shared_npc_arbiter'
        if mod_name in sys.modules:
            return sys.modules[mod_name].DEFAULT_NPC_ARBITER
        spec = importlib.util.spec_from_file_location(mod_name, candidate)
        if spec and spec.loader:
            mod = importlib.util.module_from_spec(spec)
            sys.modules[mod_name] = mod
            spec.loader.exec_module(mod)
            return mod.DEFAULT_NPC_ARBITER
    return None


class _StandaloneNpcArbiter:
    """Bản dự phòng độc lập khi `ios_web_api` chạy tách container không gắn `services/api`."""

    _COOLDOWNS = {'khoi': 30.0, 'linh': 10.0, 'minh': 45.0, 'bao': 25.0}
    _NAMES = {'khoi': 'Khôi', 'linh': 'Linh', 'minh': 'Minh', 'bao': 'Bảo'}
    _PRIORITIES = {
        'SYSTEM_ALERT': 100,
        'DIRECT_USER_REPLY': 90,
        'LINH_TUTOR': 70,
        'MINH_BOSS': 60,
        'KHOI_PACE': 50,
        'BAO_STREAK': 40,
    }
    _POOLS = {
        'khoi': {
            'greeting': (
                'Quán mở đèn đón bạn rồi. Hôm nay mình canh nhịp học thật êm nhé.',
                'Đồng hồ quầy vừa điểm nhịp mới, chọn bàn ngồi rồi bắt đầu thôi bạn.',
                'Chào bạn ghé Quán Học Bình Minh! Đặt giờ nghỉ ngắn trước cho nhẹ đầu nha.',
            ),
            'drink': (
                'Trời mát thế này làm một ly trà đào cam sả ít ngọt cho dễ tập trung nhé.',
                'Buổi sáng khởi động bằng một ly nước mát pha chanh nhẹ là vừa tỉnh vừa êm bụng.',
                'Nếu thấy hơi mỏi mắt, thử trà gạo lứt rang ấm ở quầy Khôi pha sẵn nha.',
            ),
            'drink_late': (
                'Sau 20:00 rồi, Khôi mời bạn ly trà hoa cúc ấm để học êm và ngủ ngon giấc nhé.',
                'Tối muộn tránh đồ uống gây mất ngủ nha. Một cốc sữa ấm ít đường là lựa chọn dịu nhất lúc này.',
                'Muộn rồi đó bạn ơi, Khôi đổi sang trà gừng mật ong nhạt để cơ thể thư giãn trước giờ ngủ.',
            ),
            'redirect': (
                'Khôi chỉ canh đồng hồ, pha nước và giữ lịch báo thức thôi. Phần giải bài khó bạn hỏi Linh ở bàn bên nhé!',
                'Mấy phép tính và câu hỏi chuyên môn là sở trường của Linh đó. Khôi giữ nước ấm cho hai bạn nha.',
                'Bạn chuyển câu này sang Linh để được gợi ý từng bước rõ ràng nhé, còn Khôi sẽ canh giờ nghỉ giúp bạn.',
            ),
        },
        'linh': {
            'greeting': (
                'Tớ ở bàn chữa bài đây! Cậu đọc kỹ câu hỏi rồi nói cho tớ bước đầu tiên cậu nghĩ tới nhé.',
                'Trước tiên cậu gạch chân đại lượng đề hỏi rồi viết đúng điều kiện xác định ra nháp nhé.',
                'Ý đầu tiên đang đi đúng hướng rồi đó! Bước kế tiếp cậu liên hệ lại công thức gốc xem sao.',
            ),
        },
        'minh': {
            'greeting': (
                'Mình vừa mở sổ K.04 ra xem lại. Hôm nay mình khoanh gọn một mảng hay nhầm nhất để dọn dứt điểm nhé.',
                'Chủ đề này trong sổ K.04 từng bị trượt hai lần. Mở một lượt Boss lỗi sai ngắn để gỡ hẳn nhé!',
                'Ghi chú bảng phấn: đọc chậm lại phần giả thiết có thể tránh được hơn nửa số lần nhầm đáng tiếc.',
            ),
        },
        'bao': {
            'greeting': (
                'Chuỗi ngày học của bạn đang sáng lắm đó. Làm trọn một phiên ngắn hôm nay là giữ vững phong độ!',
                'Phòng học nhóm đã sẵn sàng ghế trống. Rủ thêm một người bạn vào hẹn giờ chung cho có động lực nhé.',
                'Thẻ tổng kết ngày 9:16 của bạn gọn gàng rồi đây — nhìn lại chặng mình đã nỗ lực thấy rất xứng đáng.',
            ),
        },
    }
    _ACADEMIC_RE = re.compile(
        r'(giải\s+(?:giúp|bài|phương\s*trình|tích\s*phân|đạo\s*hàm)|tính\s+(?:giá\s*trị|mol|thể\s*tích)|tìm\s+x\b)',
        re.IGNORECASE,
    )
    _COFFEE_RE = re.compile(r'(cà\s*phê|cafe|coffee|espresso|latte|bạc\s*xỉu|cafein|caffeine)', re.IGNORECASE)

    def __init__(self) -> None:
        from collections import deque
        import threading
        import time

        self._lock = threading.Lock()
        self._users: dict[str, dict[str, Any]] = {}
        self._deque = deque
        self._time = time.monotonic

    def request_turn(
        self,
        *,
        user_id: str,
        npc_id: str | None = None,
        event_type: str = 'DIRECT_USER_REPLY',
        trigger: str = 'greeting',
        message: str | None = None,
        local_hour: int | None = None,
        online_available: bool = False,
        ai_candidate_line: str | None = None,
        candidate_events: list[dict[str, Any]] | None = None,
        release_active: bool = False,
    ) -> dict[str, Any]:
        from datetime import datetime, timedelta, timezone

        eff_hour = datetime.now(timezone(timedelta(hours=7))).hour if local_hour is None else int(local_hour) % 24
        late = eff_hour >= 20 or eff_hour < 5
        raw_npc = (npc_id or 'khoi').strip().lower()
        cid = next((k for k in self._COOLDOWNS if raw_npc.startswith(k)), 'khoi')
        pri_key = event_type.upper() if event_type.upper() in self._PRIORITIES else 'DIRECT_USER_REPLY'
        pri = self._PRIORITIES[pri_key]
        if candidate_events:
            ranked = sorted(
                candidate_events,
                key=lambda x: self._PRIORITIES.get(str(x.get('eventType') or '').upper(), 40),
                reverse=True,
            )
            top = ranked[0]
            raw_top = str(top.get('npcId') or cid).lower()
            cid = next((k for k in self._COOLDOWNS if raw_top.startswith(k)), 'khoi')
            pri_key = str(top.get('eventType') or pri_key).upper()
            pri = self._PRIORITIES.get(pri_key, pri)
            trigger = str(top.get('trigger') or trigger)
            message = str(top.get('message') or message or '')
        with self._lock:
            now = self._time()
            ust = self._users.setdefault(
                user_id,
                {'active': None, 'pri': 0, 'until': 0.0, 'cd': {}, 'recent': {}},
            )
            if release_active:
                ust['active'] = None
                ust['pri'] = 0
                ust['until'] = 0.0
                return {'released': True, 'activeNpcId': None}
            if ust['active'] and now >= ust['until']:
                ust['active'] = None
                ust['pri'] = 0
            if ust['active'] and ust['active'] != cid and pri <= ust['pri'] and pri < 100:
                return {
                    'allowed': False,
                    'reason': 'turn_locked',
                    'activeNpcId': ust['active'],
                    'requestedNpcId': cid,
                    'priorityKey': pri_key,
                    'priority': pri,
                    'retryAfterSeconds': max(1, round(ust['until'] - now)),
                    'fsmState': 'IDLE',
                    'lineVi': '',
                }
            cd_until = ust['cd'].get(cid, 0.0)
            if pri < 90 and now < cd_until:
                return {
                    'allowed': False,
                    'reason': 'cooling_down',
                    'activeNpcId': ust['active'],
                    'requestedNpcId': cid,
                    'priorityKey': pri_key,
                    'priority': pri,
                    'retryAfterSeconds': max(1, round(cd_until - now)),
                    'fsmState': 'COOLING_DOWN',
                    'lineVi': '',
                }
            redirected = 'linh' if (cid == 'khoi' and message and self._ACADEMIC_RE.search(message)) else None
            pools = self._POOLS[cid]
            pkey = 'redirect' if redirected else ('drink_late' if cid == 'khoi' and trigger in {'drink', 'drink_late', 'coffee'} and late else trigger)
            lines = pools.get(pkey) or pools['greeting']
            dq = ust['recent'].setdefault(cid, self._deque(maxlen=5))
            fresh = [ln for ln in lines if ln not in dq]
            chosen = fresh[0] if fresh else lines[0]
            if cid == 'khoi' and late:
                chosen = self._COFFEE_RE.sub('trà hoa cúc ấm', chosen)
            dq.append(chosen)
            ust['cd'][cid] = now + self._COOLDOWNS[cid]
            ust['active'] = cid
            ust['pri'] = pri
            ust['until'] = now + 8.0
            return {
                'allowed': True,
                'reason': 'ok',
                'npcId': cid,
                'npcNameVi': self._NAMES[cid],
                'priorityKey': pri_key,
                'priority': pri,
                'fsmState': 'FALLBACK_OFFLINE' if not online_available else 'ACTIVE_TURN',
                'cooldownSeconds': int(self._COOLDOWNS[cid]),
                'activeNpcId': cid,
                'lineVi': chosen,
                'redirectedToNpcId': redirected,
                'circadianGuardActive': bool(cid == 'khoi' and late),
                'offlineMode': not (online_available and bool(ai_candidate_line)),
            }


_SHARED_NPC_ARBITER = _load_shared_npc_arbiter() or _StandaloneNpcArbiter()


class _IosNpcCandidateEvent(BaseModel):
    npc_id: str = Field(alias='npcId', max_length=40)
    event_type: str = Field(default='KHOI_PACE', alias='eventType', max_length=40)
    trigger: str = Field(default='greeting', max_length=40)
    message: str | None = Field(default=None, max_length=500)
    ai_candidate_line: str | None = Field(default=None, alias='aiCandidateLine', max_length=500)

    model_config = {'populate_by_name': True}


class _IosNpcArbiterTurnBody(BaseModel):
    npc_id: str | None = Field(default='khoi', alias='npcId', max_length=40)
    event_type: str = Field(default='DIRECT_USER_REPLY', alias='eventType', max_length=40)
    trigger: str = Field(default='greeting', max_length=40)
    message: str | None = Field(default=None, max_length=500)
    local_hour: int | None = Field(default=None, alias='localHour', ge=0, le=23)
    online_available: bool = Field(default=False, alias='onlineAvailable')
    ai_candidate_line: str | None = Field(default=None, alias='aiCandidateLine', max_length=500)
    candidate_events: list[_IosNpcCandidateEvent] | None = Field(
        default=None, alias='candidateEvents', max_length=10
    )
    release_active: bool = Field(default=False, alias='releaseActive')

    model_config = {'populate_by_name': True}


class _IosAdaptiveRecordAttemptBody(BaseModel):
    subject_code: str = Field(default='TOAN', alias='subjectCode', min_length=2, max_length=32)
    topic_code: str = Field(default='tong_hop', alias='topicCode', min_length=1, max_length=96)
    topic_label_vi: str = Field(default='', alias='topicLabelVi', max_length=160)
    is_correct: bool = Field(alias='isCorrect')
    question_difficulty: float = Field(default=1000.0, alias='questionDifficulty', ge=400.0, le=2600.0)
    question_format: str = Field(default='MCQ_4', alias='questionFormat', max_length=32)
    response_ms: int = Field(default=12000, alias='responseMs', ge=500, le=600000)
    hint_count: int = Field(default=0, alias='hintCount', ge=0, le=10)
    elapsed_days: float | None = Field(default=None, alias='elapsedDays', ge=0.0, le=3650.0)
    sub_item_strong_count: int = Field(default=0, alias='subItemStrongCount', ge=0, le=4)
    local_hour: int | None = Field(default=None, alias='localHour', ge=0, le=23)

    model_config = {'populate_by_name': True}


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
                'webBuildId': '2027.01.03-t224',
                'minWebBuildId': '2027.01.03-t224',
                'forceWebUpdate': False,
                'db': 'ok' if db_ok else 'error',
                'redis': redis_status,
            }
        )

    @router.get('/api/v1/app-version')
    def app_version(request: Request) -> JSONResponse:
        pub = _resolve_public_base_url(request, cfg.ios_web_public_url)
        return ok_envelope(
            {
                'webBuildId': '2027.01.03-t224',
                'minWebBuildId': '2027.01.03-t224',
                'forceWebUpdate': False,
                'backupRequiredBeforeUpdate': False,
                'androidVersionName': '0.5.1',
                'androidVersionCode': 8,
                'minAndroidVersionCode': 2,
                'apkDownloadUrl': f'{pub}/download/mindclock-android.apk',
                'downloadPageUrl': f'{pub}/download',
                'releaseNotesVi': (
                    'Bản nâng cấp lớn: kiểm tra câu hỏi & độ vững kiến thức chặt chẽ hơn, '
                    'thêm hộp thư thông báo, bảng nhanh hôm nay, thẻ tổng kết ngày 9:16, '
                    'bạn đồng hành quán học nói chuyện lần lượt không chồng lời, '
                    'nâng cấp tiện ích màn hình chính Android và tối ưu nút bấm di động.'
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

    @router.get('/api/v1/notifications')
    def list_user_notifications(
        unread_only: bool = Query(default=False, alias='unreadOnly'),
        category: str | None = Query(default=None, max_length=24),
        limit: int = Query(default=50, ge=1, le=100),
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        return ok_envelope(
            NotificationInboxService(db).list_notifications(
                user, unread_only=unread_only, category=category, limit=limit
            )
        )

    @router.post('/api/v1/notifications/{notification_id}/read')
    def mark_notification_read(
        notification_id: str,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        return ok_envelope(NotificationInboxService(db).mark_read(user, notification_id))

    @router.post('/api/v1/notifications/read-all')
    def mark_all_notifications_read(
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        return ok_envelope(NotificationInboxService(db).mark_all_read(user))

    @router.post('/api/v1/npc/arbiter/turn')
    def npc_arbiter_turn(
        body: _IosNpcArbiterTurnBody,
        user: User = Depends(get_current_user),
    ) -> JSONResponse:
        candidates = (
            [item.model_dump(by_alias=True) for item in body.candidate_events]
            if body.candidate_events
            else None
        )
        result = _SHARED_NPC_ARBITER.request_turn(
            user_id=user.id,
            npc_id=body.npc_id,
            event_type=body.event_type,
            trigger=body.trigger,
            message=body.message,
            local_hour=body.local_hour,
            online_available=body.online_available,
            ai_candidate_line=body.ai_candidate_line,
            candidate_events=candidates,
            release_active=body.release_active,
        )
        return ok_envelope(result)

    @router.get('/api/v1/adaptive/profile')
    def get_adaptive_profile(
        subject_code: str = Query(default='TOAN', alias='subjectCode', max_length=32),
        local_hour: int | None = Query(default=None, alias='localHour', ge=0, le=23),
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        return ok_envelope(
            AdaptiveProxyService(db).get_profile(
                user, subject_code=subject_code, local_hour=local_hour
            )
        )

    @router.post('/api/v1/adaptive/record-attempt')
    def record_adaptive_attempt(
        body: _IosAdaptiveRecordAttemptBody,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        return ok_envelope(
            AdaptiveProxyService(db).record_attempt(
                user,
                subject_code=body.subject_code,
                topic_code=body.topic_code,
                topic_label_vi=body.topic_label_vi,
                is_correct=body.is_correct,
                question_difficulty=body.question_difficulty,
                question_format=body.question_format,
                response_ms=body.response_ms,
                hint_count=body.hint_count,
                elapsed_days=body.elapsed_days,
                sub_item_strong_count=body.sub_item_strong_count,
                local_hour=body.local_hour,
            )
        )

    # ------------------------------------------------------------------
    # T223: Curriculum Topics, 4:59 Story & Quests, Boss AI Arena, Leaderboards & Titles
    # ------------------------------------------------------------------
    @router.get('/api/v1/curriculum/topics')
    def get_curriculum_topics_route(
        grade: str = Query(default='12'),
        subjectCode: str = Query(default='TOAN'),
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        from app.services.cafe_game_engine_service import get_curriculum_topics

        return ok_envelope(
            get_curriculum_topics(db, user_id=user.id, grade=grade, subject_code=subjectCode)
        )

    @router.get('/api/v1/cafe/story-progress')
    def get_cafe_story_progress_route(
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        from app.services.cafe_game_engine_service import get_story_and_quests

        data = get_story_and_quests(db, user_id=user.id)
        db.commit()
        return ok_envelope(data)

    @router.post('/api/v1/cafe/quests/{quest_id}/claim')
    def post_claim_cafe_quest(
        quest_id: str,
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        from app.services.cafe_game_engine_service import claim_quest_reward

        res = claim_quest_reward(db, user_id=user.id, quest_id=quest_id)
        db.commit()
        return ok_envelope(res)

    @router.post('/api/v1/cafe/boss/start')
    def post_start_cafe_boss(
        payload: dict[str, Any] = Body(default_factory=dict),
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        from app.services.cafe_game_engine_service import start_boss_battle

        res = start_boss_battle(
            db,
            user_id=user.id,
            grade=payload.get('grade', '12'),
            subject_code=str(payload.get('subjectCode') or 'TOAN'),
            topic_id=str(payload.get('topicId') or '').strip() or None,
        )
        db.commit()
        return ok_envelope(res)

    @router.post('/api/v1/cafe/boss/{battle_id}/answer')
    def post_answer_cafe_boss(
        battle_id: str,
        payload: dict[str, Any] = Body(default_factory=dict),
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        from app.services.cafe_game_engine_service import submit_boss_answer

        res = submit_boss_answer(db, user_id=user.id, battle_id=battle_id, payload=payload)
        if 'error' in res:
            raise AppError(400, 'BATTLE_ERROR', res['error'])
        db.commit()
        return ok_envelope(res)

    @router.post('/api/v1/cafe/boss/{battle_id}/use-item')
    def post_use_cafe_boss_item(
        battle_id: str,
        payload: dict[str, Any] = Body(default_factory=dict),
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        from app.services.cafe_game_engine_service import use_boss_battle_item

        item_id = str(payload.get('itemId') or '').strip()
        res = use_boss_battle_item(db, user_id=user.id, battle_id=battle_id, item_id=item_id)
        db.commit()
        return ok_envelope(res)

    @router.get('/api/v1/leaderboards/hub')
    def get_leaderboards_hub_route(
        period: str = Query(default='weekly'),
        subjectCode: str = Query(default='TOAN'),
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        from app.services.cafe_game_engine_service import get_leaderboards_hub

        data = get_leaderboards_hub(db, user_id=user.id, period=period, subject_code=subjectCode)
        db.commit()
        return ok_envelope(data)

    @router.post('/api/v1/profile/equip-title')
    def post_equip_title(
        payload: dict[str, Any] = Body(default_factory=dict),
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> JSONResponse:
        from app.services.cafe_game_engine_service import equip_user_title

        res = equip_user_title(db, user_id=user.id, title_id=str(payload.get('titleId') or '').strip())
        db.commit()
        return ok_envelope(res)

    @router.websocket('/ws/realtime')
    async def realtime_ws(
        websocket: WebSocket,
        token: str = Query(default=''),
        db: Session = Depends(get_db),
    ) -> None:
        raw_tok = token.strip() or (websocket.cookies.get(ACCESS_COOKIE_NAME) or '')
        if not raw_tok or raw_tok == 'local_guest_alarm_only':
            await websocket.accept()
            await websocket.close(code=4401, reason='AUTH_REQUIRED')
            return
        try:
            user = AuthService(db, cfg).authenticate_token(raw_tok)
        except AppError:
            await websocket.accept()
            await websocket.close(code=4401, reason='AUTH_INVALID')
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
