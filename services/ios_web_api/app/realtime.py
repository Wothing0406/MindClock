from __future__ import annotations

import asyncio
from datetime import datetime, timezone
import json
from typing import Any

from fastapi import WebSocket

try:
    import redis.asyncio as aioredis
except ImportError:  # pragma: no cover
    aioredis = None  # type: ignore[assignment]

REDIS_CHANNEL = 'mindclock:realtime:v1'


class RealtimeHub:
    """Bộ điều phối sự kiện thời gian thực cho Web iPhone & đồng bộ đa tiến trình qua Redis Pub/Sub."""

    def __init__(self, redis_url: str = '') -> None:
        self._redis_url = redis_url.strip()
        self._sockets_by_user: dict[str, set[WebSocket]] = {}
        self._pub_client: Any = None
        self._sub_task: asyncio.Task[None] | None = None

    async def start(self) -> None:
        if not self._redis_url or aioredis is None:
            return
        try:
            self._pub_client = aioredis.from_url(self._redis_url, decode_responses=True)
            await self._pub_client.ping()
            self._sub_task = asyncio.create_task(self._redis_listen_loop())
        except Exception:
            self._pub_client = None

    async def stop(self) -> None:
        if self._sub_task is not None:
            self._sub_task.cancel()
            try:
                await self._sub_task
            except asyncio.CancelledError:
                pass
            self._sub_task = None
        if self._pub_client is not None:
            try:
                await self._pub_client.aclose()
            except Exception:
                pass
            self._pub_client = None

    async def register(self, user_id: str, ws: WebSocket) -> None:
        await ws.accept()
        self._sockets_by_user.setdefault(user_id, set()).add(ws)

    def unregister(self, user_id: str, ws: WebSocket) -> None:
        bucket = self._sockets_by_user.get(user_id)
        if bucket is not None:
            bucket.discard(ws)
            if not bucket:
                self._sockets_by_user.pop(user_id, None)

    async def publish_to_users(
        self,
        user_ids: list[str],
        event_type: str,
        payload: dict[str, Any],
    ) -> None:
        uniq_users = sorted({u for u in user_ids if u})
        if not uniq_users:
            return
        envelope = {
            'event': event_type,
            'targetUserIds': uniq_users,
            'timestamp': datetime.now(timezone.utc).isoformat(),
            'data': payload,
        }
        if self._pub_client is not None:
            try:
                await self._pub_client.publish(REDIS_CHANNEL, json.dumps(envelope, ensure_ascii=False))
                return
            except Exception:
                pass
        await self._deliver_local(uniq_users, envelope)

    async def _deliver_local(self, user_ids: list[str], envelope: dict[str, Any]) -> None:
        msg = {
            'event': envelope.get('event'),
            'timestamp': envelope.get('timestamp'),
            'data': envelope.get('data'),
        }
        for uid in user_ids:
            sockets = list(self._sockets_by_user.get(uid, ()))
            for ws in sockets:
                try:
                    await ws.send_json(msg)
                except Exception:
                    self.unregister(uid, ws)

    async def _redis_listen_loop(self) -> None:
        if aioredis is None or not self._redis_url:
            return
        backoff_sec = 1.0
        while True:
            sub_conn = aioredis.from_url(self._redis_url, decode_responses=True)
            pubsub = sub_conn.pubsub()
            try:
                await pubsub.subscribe(REDIS_CHANNEL)
                backoff_sec = 1.0
                async for item in pubsub.listen():
                    if item.get('type') != 'message':
                        continue
                    raw = item.get('data')
                    if not isinstance(raw, str):
                        continue
                    try:
                        parsed = json.loads(raw)
                    except ValueError:
                        continue
                    targets = parsed.get('targetUserIds') or []
                    if isinstance(targets, list):
                        await self._deliver_local([str(t) for t in targets], parsed)
            except asyncio.CancelledError:
                raise
            except Exception:
                await asyncio.sleep(backoff_sec)
                backoff_sec = min(backoff_sec * 2.0, 30.0)
            finally:
                try:
                    await pubsub.aclose()
                    await sub_conn.aclose()
                except Exception:
                    pass
