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


def redis_mark_once(redis_url: str, key: str, ttl_seconds: int = 14400) -> bool | None:
    """Đánh dấu 1 lần trên Redis (`SET NX EX`). Trả `True` lần đầu, `False` nếu đã tồn tại, `None` nếu không có Redis."""
    cli = _get_sync_redis(redis_url)
    if cli is None:
        return None
    try:
        return bool(cli.set(f'mc:once:{key}', '1', nx=True, ex=ttl_seconds))
    except Exception:
        return None


def redis_append_json_list(
    redis_url: str,
    key: str,
    item: dict[str, Any],
    *,
    max_items: int = 60,
    ttl_seconds: int = 86400 * 7,
) -> bool:
    import json

    cli = _get_sync_redis(redis_url)
    if cli is None:
        return False
    try:
        rkey = f'mc:list:{key}'
        pipe = cli.pipeline()
        pipe.rpush(rkey, json.dumps(item, ensure_ascii=False))
        pipe.ltrim(rkey, -max_items, -1)
        pipe.expire(rkey, ttl_seconds)
        pipe.execute()
        return True
    except Exception:
        return False


def redis_get_json_list(redis_url: str, key: str, *, limit: int = 60) -> list[dict[str, Any]] | None:
    import json

    cli = _get_sync_redis(redis_url)
    if cli is None:
        return None
    try:
        raw_items = cli.lrange(f'mc:list:{key}', -limit, -1)
        out: list[dict[str, Any]] = []
        for raw in raw_items or []:
            parsed = json.loads(raw)
            if isinstance(parsed, dict):
                out.append(parsed)
        return out
    except Exception:
        return None
