from __future__ import annotations

import logging
from typing import Any

logger = logging.getLogger(__name__)

try:
    import redis as sync_redis  # type: ignore
except ImportError:  # pragma: no cover
    sync_redis = None  # type: ignore

_SYNC_CLIENT_CACHE: dict[str, Any] = {}


def _get_sync_redis(redis_url: str) -> Any | None:
    url = (redis_url or '').strip()
    if not url or sync_redis is None:
        return None
    cli = _SYNC_CLIENT_CACHE.get(url)
    if cli is None:
        cli = sync_redis.from_url(
            url,
            decode_responses=True,
            socket_connect_timeout=1.0,
            socket_timeout=1.0,
        )
        _SYNC_CLIENT_CACHE[url] = cli
    return cli


def check_redis_sliding_window(
    redis_url: str,
    key: str,
    limit: int,
    window_seconds: int = 60,
) -> bool | None:
    """Trả về `True` (được phép), `False` (bị giới hạn), hoặc `None` nếu Redis chưa sẵn sàng."""
    cli = _get_sync_redis(redis_url)
    if cli is None:
        return None
    try:
        pipe = cli.pipeline()
        rkey = f'mc:rl:{key}'
        pipe.incr(rkey)
        pipe.expire(rkey, window_seconds, nx=True)
        count, _ = pipe.execute()
        return int(count) <= int(limit)
    except Exception:
        return None


def acquire_distributed_lock(
    redis_url: str,
    lock_key: str,
    ttl_seconds: int = 1800,
) -> bool:
    """Khóa phân tán Redis `SET NX EX` cho tác vụ nền multi-worker; fallback True nếu chạy đơn lẻ không có Redis."""
    cli = _get_sync_redis(redis_url)
    if cli is None:
        return True
    try:
        return bool(cli.set(f'mc:lock:{lock_key}', '1', nx=True, ex=ttl_seconds))
    except Exception:
        return True


def check_redis_health(redis_url: str) -> str:
    url = (redis_url or '').strip()
    if not url:
        return 'unconfigured'
    if sync_redis is None:
        return 'unconfigured'
    try:
        cli = _get_sync_redis(url)
        return 'ok' if (cli is not None and cli.ping()) else 'error'
    except Exception:
        return 'error'
