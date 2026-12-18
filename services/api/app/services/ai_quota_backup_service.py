"""Dich vu quan ly Quota AI, Sao luu tu dong (Auto-Backup) va Tu phuc hoi khi hoi luot (T183).

Dam bao:
1. Khi nguoi dung gan het luot trong ngay (>= 80%) hoac gap gioi han 429 tu upstream:
   he thong tu dong chup lai trang thai bai dang lam / yeu cau dang gui vao ``ai_work_backups``
   (loc bo anh base64 tho de bao ve quyen rieng tu).
2. Khi luot AI hoi lai sau ``reset_at``: client va endpoint ``/v1/ai/backups/{id}/resume``
   tu dong thuc thi tiep phan viec dang do va tra ket qua cho hoc sinh.
3. Nhan trang thai hoan toan bang tieng Viet tu nhien, khong dung thuat ngu ky thuat.
"""

from __future__ import annotations

from datetime import datetime, timedelta, timezone
import logging
import math
from typing import Any

from sqlalchemy import desc, select
from sqlalchemy.orm import Session

from app.config import Settings
from app.db.models import AiQuotaCounter, AiWorkBackup
from app.services.ai_system_prompts import (
    AI_PROMPT_REGISTRY_VERSION,
    get_ai_roles_student_summary,
)
from app.services.eduskills_adapter import normalize_subject_code

logger = logging.getLogger(__name__)

UPSTREAM_COOLDOWN_SCOPE_KEY = 'upstream:gemini:cooldown'

_SENSITIVE_BINARY_KEYS = {
    'imageBase64',
    'image_base64',
    'handwrittenImageBase64',
    'audioBase64',
    'audioWavBase64',
}


def utc_now() -> datetime:
    return datetime.now(timezone.utc)


def ensure_utc(dt: datetime | None) -> datetime | None:
    if dt is None:
        return None
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def next_utc_midnight(ref: datetime | None = None) -> datetime:
    base = ensure_utc(ref) or utc_now()
    return (base + timedelta(days=1)).replace(hour=0, minute=0, second=0, microsecond=0)


def daily_user_scope_key(user_id: str, ref: datetime | None = None) -> str:
    base = ensure_utc(ref) or utc_now()
    return f'user:{user_id}:day:{base.date().isoformat()}'


def sanitize_backup_payload(payload: dict[str, Any] | None) -> dict[str, Any]:
    """Lọc bỏ dữ liệu nhị phân ảnh/âm thanh thô trước khi lưu bản sao lưu xuống DB."""
    if not isinstance(payload, dict):
        return {}
    cleaned: dict[str, Any] = {}
    for k, v in payload.items():
        if k in _SENSITIVE_BINARY_KEYS:
            cleaned[f'{k}Omitted'] = bool(v)
            continue
        if isinstance(v, dict):
            cleaned[k] = sanitize_backup_payload(v)
        elif isinstance(v, list):
            cleaned[k] = [
                sanitize_backup_payload(item) if isinstance(item, dict) else item
                for item in v[:80]
            ]
        else:
            cleaned[k] = v
    return cleaned


def serialize_work_backup(row: AiWorkBackup) -> dict[str, Any]:
    return {
        'id': row.id,
        'clientBackupId': row.client_backup_id,
        'taskType': row.task_type,
        'subjectCode': row.subject_code,
        'titleVi': row.title_vi,
        'payload': row.payload_json or {},
        'result': row.result_json or {},
        'status': row.status,
        'reason': row.reason,
        'resumeAfterIso': ensure_utc(row.resume_after_at).isoformat()
        if row.resume_after_at
        else None,
        'errorMessageVi': row.error_message_vi or '',
        'createdAtIso': ensure_utc(row.created_at).isoformat() if row.created_at else None,
        'updatedAtIso': ensure_utc(row.updated_at).isoformat() if row.updated_at else None,
    }


def _get_or_create_daily_counter(
    db: Session,
    user_id: str,
    settings: Settings,
    now: datetime,
) -> AiQuotaCounter:
    scope = daily_user_scope_key(user_id, now)
    limit = max(1, int(getattr(settings, 'ai_daily_quota_per_user', 80) or 80))
    row = db.scalar(select(AiQuotaCounter).where(AiQuotaCounter.scope_key == scope))
    if row is None:
        row = AiQuotaCounter(
            scope_key=scope,
            user_id=user_id,
            used_count=0,
            daily_limit=limit,
            reset_at=next_utc_midnight(now),
        )
        db.add(row)
        db.flush()
    elif row.daily_limit != limit:
        row.daily_limit = limit
    return row


def _get_active_upstream_cooldown(db: Session, now: datetime) -> AiQuotaCounter | None:
    row = db.scalar(
        select(AiQuotaCounter).where(AiQuotaCounter.scope_key == UPSTREAM_COOLDOWN_SCOPE_KEY)
    )
    if row is None:
        return None
    reset_at = ensure_utc(row.reset_at)
    if reset_at is not None and reset_at > now:
        return row
    return None


def get_quota_snapshot(
    db: Session,
    user_id: str,
    settings: Settings,
    *,
    include_backups: bool = True,
) -> dict[str, Any]:
    now = utc_now()
    counter = _get_or_create_daily_counter(db, user_id, settings, now)
    daily_limit = max(1, int(counter.daily_limit or 80))
    used_today = max(0, int(counter.used_count or 0))
    remaining = max(0, daily_limit - used_today)
    ratio = min(1.0, used_today / float(daily_limit))

    near_ratio = float(getattr(settings, 'ai_near_limit_ratio', 0.80) or 0.80)
    near_threshold = max(1, min(daily_limit, int(math.ceil(daily_limit * near_ratio))))

    cooldown = _get_active_upstream_cooldown(db, now)
    counter_reset = ensure_utc(counter.reset_at) or next_utc_midnight(now)

    if cooldown is not None:
        cd_reset = ensure_utc(cooldown.reset_at) or (now + timedelta(seconds=60))
        retry_after = max(1, int((cd_reset - now).total_seconds()))
        status_code = 'exhausted'
        reset_at_iso = cd_reset.isoformat()
        label_vi = 'Trợ lý tạm nghỉ ít phút để hồi lượt, bài của bạn đã được lưu sẵn sàng tiếp tục.'
    elif used_today >= daily_limit:
        retry_after = max(1, int((counter_reset - now).total_seconds()))
        status_code = 'exhausted'
        reset_at_iso = counter_reset.isoformat()
        label_vi = 'Bạn đã dùng hết lượt trợ lý nhanh hôm nay. Bản sao lưu sẽ tự tiếp tục khi sang ngày mới.'
    elif used_today >= near_threshold or (daily_limit >= 10 and remaining <= 3):
        retry_after = 0
        status_code = 'near_limit'
        reset_at_iso = counter_reset.isoformat()
        label_vi = (
            f'Hôm nay sắp hết lượt nhanh (còn {remaining} lượt) — '
            'bài đang làm sẽ tự động lưu phòng khi tạm nghỉ.'
        )
    else:
        retry_after = 0
        status_code = 'ok'
        reset_at_iso = counter_reset.isoformat()
        label_vi = f'Trợ lý học tập sẵn sàng (còn {remaining}/{daily_limit} lượt hôm nay).'

    backups: list[dict[str, Any]] = []
    if include_backups:
        rows = list(
            db.scalars(
                select(AiWorkBackup)
                .where(
                    AiWorkBackup.user_id == user_id,
                    AiWorkBackup.status.in_(['saved', 'pending_resume']),
                )
                .order_by(desc(AiWorkBackup.updated_at))
                .limit(12)
            )
        )
        backups = [serialize_work_backup(r) for r in rows]

    return {
        'status': status_code,
        'usedToday': used_today,
        'dailyLimit': daily_limit,
        'remaining': remaining,
        'usageRatio': round(ratio, 3),
        'nearLimitThreshold': near_threshold,
        'resetAtIso': reset_at_iso,
        'retryAfterSeconds': retry_after,
        'statusLabelVi': label_vi,
        'promptRegistryVersion': AI_PROMPT_REGISTRY_VERSION,
        'rolesSummaryVi': get_ai_roles_student_summary(),
        'activeBackups': backups,
    }


def upsert_work_backup(
    db: Session,
    *,
    user_id: str,
    client_backup_id: str,
    task_type: str,
    subject_code: str,
    title_vi: str,
    payload: dict[str, Any],
    status: str = 'saved',
    reason: str = 'near_limit',
    resume_after_at: datetime | None = None,
    error_message_vi: str = '',
) -> AiWorkBackup:
    clean_client_id = (client_backup_id or '').strip()[:120] or f'{task_type}_{int(utc_now().timestamp())}'
    clean_subj = normalize_subject_code(subject_code or 'TOAN')
    clean_payload = sanitize_backup_payload(payload)
    row = db.scalar(
        select(AiWorkBackup).where(
            AiWorkBackup.user_id == user_id,
            AiWorkBackup.client_backup_id == clean_client_id,
        )
    )
    if row is None:
        row = AiWorkBackup(
            user_id=user_id,
            client_backup_id=clean_client_id,
            task_type=(task_type or 'exam_draft')[:32],
            subject_code=clean_subj,
            title_vi=(title_vi or 'Bản lưu bài học').strip()[:190],
            payload_json=clean_payload,
            status=status[:24],
            reason=reason[:24],
            resume_after_at=ensure_utc(resume_after_at),
            error_message_vi=(error_message_vi or '').strip()[:400],
        )
        db.add(row)
    else:
        row.task_type = (task_type or row.task_type)[:32]
        row.subject_code = clean_subj
        if title_vi:
            row.title_vi = title_vi.strip()[:190]
        row.payload_json = clean_payload
        row.status = status[:24]
        row.reason = reason[:24]
        if resume_after_at is not None:
            row.resume_after_at = ensure_utc(resume_after_at)
        row.error_message_vi = (error_message_vi or '').strip()[:400]
        row.updated_at = utc_now()
    db.commit()
    db.refresh(row)
    return row


def list_work_backups(db: Session, *, user_id: str, limit: int = 20) -> list[AiWorkBackup]:
    return list(
        db.scalars(
            select(AiWorkBackup)
            .where(
                AiWorkBackup.user_id == user_id,
                AiWorkBackup.status != 'discarded',
            )
            .order_by(desc(AiWorkBackup.updated_at))
            .limit(max(1, min(limit, 50)))
        )
    )


def mark_upstream_quota_exhausted(
    db: Session,
    *,
    user_id: str,
    settings: Settings,
    retry_after_seconds: int = 0,
    task_type: str,
    subject_code: str,
    title_vi: str,
    payload: dict[str, Any],
    client_backup_id: str | None = None,
) -> tuple[dict[str, Any], AiWorkBackup]:
    now = utc_now()
    cooldown_sec = max(
        15,
        int(retry_after_seconds or getattr(settings, 'ai_upstream_cooldown_seconds', 120) or 120),
    )
    reset_at = now + timedelta(seconds=cooldown_sec)
    cooldown = db.scalar(
        select(AiQuotaCounter).where(AiQuotaCounter.scope_key == UPSTREAM_COOLDOWN_SCOPE_KEY)
    )
    if cooldown is None:
        cooldown = AiQuotaCounter(
            scope_key=UPSTREAM_COOLDOWN_SCOPE_KEY,
            user_id=None,
            used_count=1,
            daily_limit=1,
            last_exhausted_at=now,
            reset_at=reset_at,
        )
        db.add(cooldown)
    else:
        cooldown.used_count = int(cooldown.used_count or 0) + 1
        cooldown.last_exhausted_at = now
        cooldown.reset_at = reset_at
        cooldown.updated_at = now
    db.commit()

    backup = upsert_work_backup(
        db,
        user_id=user_id,
        client_backup_id=client_backup_id or f'auto_{task_type}_{int(now.timestamp())}',
        task_type=task_type,
        subject_code=subject_code,
        title_vi=title_vi,
        payload=payload,
        status='pending_resume',
        reason='exhausted',
        resume_after_at=reset_at,
        error_message_vi='Hệ thống vừa chạm giới hạn tạm thời, đã tự lưu yêu cầu để làm tiếp khi hồi lượt.',
    )
    snap = get_quota_snapshot(db, user_id, settings)
    return snap, backup


def check_and_consume_ai_quota(
    db: Session,
    *,
    user_id: str,
    settings: Settings,
    task_type: str,
    subject_code: str,
    title_vi: str,
    payload: dict[str, Any],
    client_backup_id: str | None = None,
) -> tuple[bool, dict[str, Any], AiWorkBackup | None]:
    """Kiểm tra và trừ 1 lượt AI; nếu đã hết quota sẽ tự tạo bản sao lưu `pending_resume`."""
    now = utc_now()
    snap = get_quota_snapshot(db, user_id, settings, include_backups=False)
    if snap['status'] == 'exhausted':
        try:
            resume_dt = datetime.fromisoformat(snap['resetAtIso'])
        except Exception:
            resume_dt = now + timedelta(seconds=60)
        backup = upsert_work_backup(
            db,
            user_id=user_id,
            client_backup_id=client_backup_id or f'auto_{task_type}_{int(now.timestamp())}',
            task_type=task_type,
            subject_code=subject_code,
            title_vi=title_vi,
            payload=payload,
            status='pending_resume',
            reason='exhausted',
            resume_after_at=resume_dt,
            error_message_vi='Đã hết lượt nhanh tạm thời, yêu cầu của bạn đã được lưu an toàn.',
        )
        return False, get_quota_snapshot(db, user_id, settings), backup

    counter = _get_or_create_daily_counter(db, user_id, settings, now)
    counter.used_count = int(counter.used_count or 0) + 1
    counter.updated_at = now
    db.commit()
    return True, get_quota_snapshot(db, user_id, settings, include_backups=False), None
