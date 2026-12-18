from __future__ import annotations

import base64
import json
import logging
from typing import Any

from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat
from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from app.config import Settings
from app.db.models import WebPushSubscription

logger = logging.getLogger(__name__)

try:
    from pywebpush import WebPushException, webpush  # type: ignore
except ImportError:  # pragma: no cover
    WebPushException = Exception  # type: ignore
    webpush = None  # type: ignore


def generate_vapid_keypair() -> tuple[str, str]:
    """Sinh cặp VAPID public/private (URL-safe base64 raw EC P-256) không cần thư viện ngoài."""
    priv = ec.generate_private_key(ec.SECP256R1())
    priv_bytes = priv.private_numbers().private_value.to_bytes(32, 'big')
    pub_bytes = priv.public_key().public_bytes(Encoding.X962, PublicFormat.UncompressedPoint)
    pub_b64 = base64.urlsafe_b64encode(pub_bytes).rstrip(b'=').decode('ascii')
    priv_b64 = base64.urlsafe_b64encode(priv_bytes).rstrip(b'=').decode('ascii')
    return pub_b64, priv_b64


def upsert_push_subscription(
    db: Session,
    *,
    user_id: str,
    endpoint: str,
    p256dh: str,
    auth: str,
    user_agent: str = '',
) -> WebPushSubscription:
    clean_ep = endpoint.strip()[:1024]
    existing = db.scalar(
        select(WebPushSubscription).where(WebPushSubscription.endpoint == clean_ep)
    )
    if existing is not None:
        existing.user_id = user_id
        existing.p256dh = p256dh.strip()[:256]
        existing.auth = auth.strip()[:128]
        existing.user_agent = user_agent.strip()[:255]
        db.commit()
        db.refresh(existing)
        return existing

    sub = WebPushSubscription(
        user_id=user_id,
        endpoint=clean_ep,
        p256dh=p256dh.strip()[:256],
        auth=auth.strip()[:128],
        user_agent=user_agent.strip()[:255],
    )
    db.add(sub)
    db.commit()
    db.refresh(sub)
    return sub


def delete_push_subscription(db: Session, *, user_id: str, endpoint: str) -> int:
    res = db.execute(
        delete(WebPushSubscription).where(
            WebPushSubscription.user_id == user_id,
            WebPushSubscription.endpoint == endpoint.strip()[:1024],
        )
    )
    db.commit()
    return int(res.rowcount or 0)


def send_web_push_to_user(
    db: Session,
    settings: Settings,
    *,
    user_id: str,
    title: str,
    body: str,
    url: str = '/',
    tag: str = 'mindclock-push',
) -> int:
    """Gửi Web Push tới toàn bộ subscription của user; tự dọn subscription 404/410 hết hạn."""
    priv_key = settings.vapid_private_key.get_secret_value().strip()
    if not priv_key or not settings.vapid_public_key.strip() or webpush is None:
        return 0

    subs = list(
        db.scalars(
            select(WebPushSubscription).where(WebPushSubscription.user_id == user_id)
        )
    )
    if not subs:
        return 0

    payload_str = json.dumps(
        {'title': title, 'body': body, 'url': url, 'tag': tag},
        ensure_ascii=False,
    )
    sent = 0
    for sub in subs:
        try:
            webpush(
                subscription_info={
                    'endpoint': sub.endpoint,
                    'keys': {'p256dh': sub.p256dh, 'auth': sub.auth},
                },
                data=payload_str,
                vapid_private_key=priv_key,
                vapid_claims={'sub': settings.vapid_subject or 'mailto:hotro@mindclock.online'},
                timeout=6,
            )
            sent += 1
        except WebPushException as exc:
            status_code = getattr(getattr(exc, 'response', None), 'status_code', None)
            if status_code in {404, 410}:
                db.delete(sub)
                db.commit()
            else:
                logger.warning('Web Push error for user %s: %s', user_id, exc)
        except Exception as exc:
            logger.warning('Web Push dispatch error for user %s: %s', user_id, exc)
    return sent
