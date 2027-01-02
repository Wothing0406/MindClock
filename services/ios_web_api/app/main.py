from __future__ import annotations

from collections import deque
from contextlib import asynccontextmanager
import time

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.gzip import GZipMiddleware
from sqlalchemy import inspect as sa_inspect

from app.config import IosWebApiSettings, get_settings
from app.db import Base, build_engine, create_session_factory, db_session_dependency
from app.envelope import AppError, err_envelope
from app.models import AdaptiveTopicState, UserEquippedTitle, UserGameProgress, UserNotification
from app.realtime import RealtimeHub
from app.routers import build_api_router


def create_ios_web_app(settings: IosWebApiSettings | None = None) -> FastAPI:
    cfg = settings or get_settings()
    engine = build_engine(cfg)
    session_factory = create_session_factory(engine)
    hub = RealtimeHub(redis_url=cfg.redis_url)

    def _get_db():
        yield from db_session_dependency(session_factory)

    @asynccontextmanager
    async def lifespan(_app: FastAPI):
        if cfg.app_env.lower() in {'development', 'test', 'local'}:
            if not sa_inspect(engine).has_table('alembic_version'):
                Base.metadata.create_all(bind=engine)
            else:
                # Đảm bảo 4 bảng mới của T153 luôn sẵn sàng kể cả trước khi chạy `alembic upgrade head` cục bộ
                for tbl in (
                    Base.metadata.tables['ios_alarm_sync_states'],
                    Base.metadata.tables['group_study_schedules'],
                    Base.metadata.tables['group_study_schedule_members'],
                    Base.metadata.tables['web_auth_handoffs'],
                    Base.metadata.tables['email_otp_codes'],
                ):
                    tbl.create(bind=engine, checkfirst=True)
        # Bảo đảm bảng mới của T222 luôn tồn tại (an toàn idempotent với checkfirst=True)
        for tbl in (
            UserNotification.__table__,
            AdaptiveTopicState.__table__,
            UserGameProgress.__table__,
            UserEquippedTitle.__table__,
        ):
            tbl.create(bind=engine, checkfirst=True)
        await hub.start()
        try:
            yield
        finally:
            await hub.stop()
            engine.dispose()

    app = FastAPI(
        title='MindClock iOS Web BFF API',
        version='1.0.0',
        lifespan=lifespan,
    )

    is_prod_env = cfg.app_env.lower() == 'production'
    default_origins = (
        ['https://mindclock.online', 'https://www.mindclock.online']
        if is_prod_env
        else ['*']
    )
    cors_regex = (
        r'^https://([a-zA-Z0-9-]+\.)?mindclock\.online$'
        if is_prod_env
        else r'^https://([a-zA-Z0-9-]+\.)?(mindclock\.online|trycloudflare\.com|workers\.dev)$'
    )
    app.add_middleware(
        CORSMiddleware,
        allow_origins=cfg.cors_origins_list or default_origins,
        allow_origin_regex=cors_regex,
        allow_credentials=True,
        allow_methods=['*'],
        allow_headers=['*'],
    )
    app.add_middleware(GZipMiddleware, minimum_size=500)

    rate_buckets: dict[str, deque[float]] = {}

    @app.middleware('http')
    async def _ios_web_security_and_rate_limit(request: Request, call_next):
        path = request.url.path
        if cfg.app_env.lower() != 'test' and path.startswith('/api/v1/auth/'):
            ip = (
                request.headers.get('cf-connecting-ip')
                or (request.headers.get('x-forwarded-for') or '').split(',')[0].strip()
                or (request.client.host if request.client else 'local')
            )
            now = time.monotonic()
            if len(rate_buckets) > 2048:
                for k in [k for k, dq in rate_buckets.items() if not dq or (now - dq[-1] >= 60.0)]:
                    rate_buckets.pop(k, None)
            q = rate_buckets.setdefault(f'auth:{ip}', deque())
            while q and now - q[0] >= 60.0:
                q.popleft()
            if len(q) >= 30:
                resp_429 = err_envelope(
                    429,
                    'RATE_LIMITED',
                    'Bạn thao tác hơi nhanh, vui lòng đợi ít giây rồi thử lại nhé.',
                )
                resp_429.headers['Retry-After'] = '60'
                return resp_429
            q.append(now)

        response = await call_next(request)
        response.headers.setdefault('X-Content-Type-Options', 'nosniff')
        response.headers.setdefault('X-Frame-Options', 'DENY')
        response.headers.setdefault('Referrer-Policy', 'strict-origin-when-cross-origin')
        response.headers.setdefault('Permissions-Policy', 'geolocation=(), payment=()')
        return response

    @app.exception_handler(AppError)
    async def _handle_app_error(_request: Request, exc: AppError):
        return err_envelope(exc.status_code, exc.code, exc.message)

    @app.exception_handler(RequestValidationError)
    async def _handle_validation_error(_request: Request, exc: RequestValidationError):
        first_msg = 'Thông tin nhập chưa hợp lệ. Bạn kiểm tra lại các ô vừa điền nhé.'
        errs = exc.errors()
        if errs:
            raw_m = str(errs[0].get('msg') or '')
            if 'Value error,' in raw_m:
                first_msg = raw_m.split('Value error,', 1)[1].strip()
        return err_envelope(422, 'VALIDATION_ERROR', first_msg)

    @app.exception_handler(Exception)
    async def _handle_unexpected_error(_request: Request, _exc: Exception):
        return err_envelope(500, 'INTERNAL_ERROR', 'Máy chủ đang bận trong giây lát. Bạn hãy thử lại nhé.')

    app.include_router(build_api_router(get_db=_get_db, cfg=cfg, hub=hub))
    app.state.realtime_hub = hub
    app.state.session_factory = session_factory
    return app


app = create_ios_web_app()
