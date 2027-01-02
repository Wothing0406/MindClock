import asyncio
from collections import deque
from contextlib import asynccontextmanager
from datetime import datetime, timedelta, timezone
from pathlib import Path
import time
from typing import Callable

from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.gzip import GZipMiddleware
from fastapi.responses import FileResponse, HTMLResponse, JSONResponse, RedirectResponse
from sqlalchemy import inspect as sa_inspect
from sqlalchemy.orm import sessionmaker, Session

from app.auth.verify_token import build_auth_dependency
from app.config import Settings, get_settings
from app.db.base import Base, build_engine, create_session_factory, db_session_dependency
from app.db.seed import seed_approved_questions
from app.demo_ui import create_demo_router
try:
    from app.product_ui import create_product_router
except ImportError:  # pragma: no cover
    create_product_router = None
from app.routes.auth import create_auth_router
from app.routes.v1 import create_v1_router
from app.routes.v1_npc_arbiter import create_npc_arbiter_router
from app.routes.v1_game_cafe import create_game_cafe_router
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.gemini_service import GeminiService
from app.services.question_generator import run_daily_curriculum_warmup
from app.services.redis_runtime import acquire_distributed_lock, check_redis_sliding_window
from app.services.vnhsge_corpus_analyzer import ensure_distilled_vnhsge_templates_seeded
from app.web_portal import create_web_portal_router


def create_app(
    settings: Settings | None = None,
    *,
    gemini_factory: Callable[[Settings], GeminiService] | None = None,
) -> FastAPI:
    cfg = settings or get_settings()
    engine = build_engine(cfg)
    session_factory: sessionmaker[Session] = create_session_factory(engine)

    def _get_db():
        yield from db_session_dependency(session_factory)

    def _get_settings_override() -> Settings:
        return cfg

    current_user_dep = build_auth_dependency(_get_db)

    @asynccontextmanager
    async def lifespan(_app: FastAPI):
        # Chỉ tự create_all khi DB chưa do Alembic quản lý (tránh tạo bảng vượt trước alembic_version trên PostgreSQL).
        if cfg.app_env.lower() in {'development', 'test', 'local'}:
            if not sa_inspect(engine).has_table('alembic_version'):
                Base.metadata.create_all(bind=engine)
            with session_factory() as db:
                seed_approved_questions(db)

        warmup_task: asyncio.Task[None] | None = None
        if cfg.app_env.lower() != 'test':
            async def _daily_0500_warmup_loop() -> None:
                vn_tz = timezone(timedelta(hours=7))
                while True:
                    try:
                        now_vn = datetime.now(vn_tz)
                        if now_vn.hour >= 5:
                            lock_key = f'daily_0500_warmup:{now_vn.date().isoformat()}'
                            if acquire_distributed_lock(cfg.redis_url, lock_key, ttl_seconds=43200):
                                def _run_once() -> None:
                                    with session_factory() as db:
                                        store = FirestoreBankStore(db, settings=cfg)
                                        ensure_distilled_vnhsge_templates_seeded(store)
                                        run_daily_curriculum_warmup(
                                            store,
                                            settings=cfg,
                                            ref_date=now_vn.date(),
                                        )
                                        db.commit()
                                await asyncio.to_thread(_run_once)
                            next_run = (now_vn + timedelta(days=1)).replace(
                                hour=5, minute=0, second=5, microsecond=0
                            )
                        else:
                            next_run = now_vn.replace(
                                hour=5, minute=0, second=5, microsecond=0
                            )
                        sleep_s = max(60.0, (next_run - datetime.now(vn_tz)).total_seconds())
                        await asyncio.sleep(min(sleep_s, 3600.0))
                    except asyncio.CancelledError:
                        break
                    except Exception:
                        await asyncio.sleep(300.0)

            warmup_task = asyncio.create_task(_daily_0500_warmup_loop())

        try:
            yield
        finally:
            if warmup_task is not None:
                warmup_task.cancel()
                try:
                    await warmup_task
                except asyncio.CancelledError:
                    pass
            engine.dispose()

    app = FastAPI(
        title='MindClock API v1',
        version='0.1.0',
        lifespan=lifespan,
    )
    app.dependency_overrides[get_settings] = _get_settings_override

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

    # shortcut: in-memory per-process sliding window; move to Redis when scaling beyond 1 uvicorn worker
    rate_buckets: dict[str, deque[float]] = {}
    _csp_header = (
        "default-src 'self'; "
        "script-src 'self' https://accounts.google.com/gsi/client; "
        "style-src 'self' 'unsafe-inline' https://accounts.google.com/gsi/style; "
        "img-src 'self' data: blob: https://*.googleusercontent.com; "
        "media-src 'self' data:; "
        "connect-src 'self' https://accounts.google.com/gsi/; "
        "frame-src https://accounts.google.com/gsi/; "
        "frame-ancestors 'none'; "
        "base-uri 'self'; "
        "form-action 'self'"
    )

    @app.middleware('http')
    async def _security_and_rate_limit_middleware(request: Request, call_next):
        path = request.url.path
        if cfg.rate_limit_enabled and cfg.app_env.lower() != 'test':
            limit = 0
            bucket_scope = ''
            if path.startswith('/v1/auth/'):
                limit = cfg.rate_limit_auth_per_min
                bucket_scope = 'auth'
            elif (
                path.startswith('/v1/cafe/npc/')
                or path == '/v1/questions/personalized'
                or path.startswith('/v1/exams/generate')
            ):
                limit = cfg.rate_limit_ai_per_min
                bucket_scope = 'ai'
            if limit > 0:
                ip = (
                    request.headers.get('cf-connecting-ip')
                    or (request.headers.get('x-forwarded-for') or '').split(',')[0].strip()
                    or (request.client.host if request.client else 'local')
                )
                key = f'{bucket_scope}:{ip}'
                redis_allowed = check_redis_sliding_window(cfg.redis_url, key, limit, window_seconds=60)
                if redis_allowed is False:
                    return JSONResponse(
                        status_code=429,
                        headers={'Retry-After': '60'},
                        content={
                            'error': {
                                'code': 'RATE_LIMITED',
                                'message': 'Bạn thao tác hơi nhanh, vui lòng thử lại sau ít giây nhé.',
                            }
                        },
                    )
                if redis_allowed is None:
                    now = time.monotonic()
                    if len(rate_buckets) > 2048:
                        stale_keys = [
                            k for k, dq in rate_buckets.items()
                            if not dq or (now - dq[-1] >= 60.0)
                        ]
                        for k in stale_keys:
                            rate_buckets.pop(k, None)
                    q = rate_buckets.setdefault(key, deque())
                    while q and now - q[0] >= 60.0:
                        q.popleft()
                    if len(q) >= limit:
                        return JSONResponse(
                            status_code=429,
                            headers={'Retry-After': '60'},
                            content={
                                'error': {
                                    'code': 'RATE_LIMITED',
                                    'message': 'Bạn thao tác hơi nhanh, vui lòng thử lại sau ít giây nhé.',
                                }
                            },
                        )
                    q.append(now)

        response = await call_next(request)
        response.headers.setdefault('X-Content-Type-Options', 'nosniff')
        response.headers.setdefault('X-Frame-Options', 'DENY')
        response.headers.setdefault('Referrer-Policy', 'strict-origin-when-cross-origin')
        response.headers.setdefault('Permissions-Policy', 'geolocation=(), payment=()')
        ctype = (response.headers.get('content-type') or '').lower()
        if ctype.startswith('text/html') and not path.startswith(('/docs', '/redoc')):
            response.headers.setdefault('Content-Security-Policy', _csp_header)
        return response

    @app.exception_handler(HTTPException)
    async def _mindclock_http_exception_handler(
        _request: Request, exc: HTTPException
    ) -> JSONResponse:
        if isinstance(exc.detail, dict) and 'error' in exc.detail:
            return JSONResponse(status_code=exc.status_code, content=exc.detail)
        return JSONResponse(status_code=exc.status_code, content={'detail': exc.detail})

    app.include_router(create_auth_router(get_db=_get_db))
    app.include_router(
        create_v1_router(
            get_db=_get_db,
            get_current_user=current_user_dep,
            gemini_factory=gemini_factory,
        )
    )
    app.include_router(create_npc_arbiter_router(get_current_user=current_user_dep))
    app.include_router(create_game_cafe_router(get_current_user=current_user_dep))
    app.include_router(create_web_portal_router())
    if cfg.app_env.lower() in {'development', 'test', 'local'}:
        app.include_router(create_demo_router())
        if create_product_router is not None:
            app.include_router(create_product_router())

    def _resolve_repo_file(*parts: str) -> Path | None:
        here = Path(__file__).resolve()
        for base in here.parents[:4]:
            candidate = base.joinpath(*parts)
            if candidate.is_file():
                return candidate
        return None

    @app.api_route('/download', methods=['GET', 'HEAD'], response_class=HTMLResponse, include_in_schema=False)
    def download_landing() -> HTMLResponse:
        html_path = _resolve_repo_file('docs', 'download', 'index.html')
        if html_path is not None:
            return HTMLResponse(content=html_path.read_text(encoding='utf-8'))
        return HTMLResponse(
            content=(
                '<!doctype html><html lang="vi"><meta charset="utf-8">'
                '<title>Tải MindClock Android APK</title>'
                '<body><h1>MindClock Android</h1>'
                '<p><a href="/download/mindclock-android.apk">Tải mindclock-android.apk</a></p>'
                '</body></html>'
            )
        )

    @app.api_route('/download/mindclock-android.apk', methods=['GET', 'HEAD'], include_in_schema=False)
    def download_android_apk():
        cdn_url = cfg.apk_download_redirect_url.strip()
        if cdn_url:
            return RedirectResponse(url=cdn_url, status_code=302)
        apk_path = _resolve_repo_file('dist', 'apk', 'mindclock-android.apk')
        if apk_path is None:
            raise HTTPException(
                status_code=404,
                detail={'error': {'code': 'APK_NOT_FOUND', 'message': 'Chưa có file APK phát hành trên máy chủ.'}},
            )
        return FileResponse(
            path=apk_path,
            media_type='application/vnd.android.package-archive',
            filename='mindclock-android.apk',
        )

    return app


app = create_app()
