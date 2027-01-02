"""Persistent Notification Center Backend cho `services/ios_web_api` (T222)."""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

from sqlalchemy import func, select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.db import User
from app.envelope import AppError
from app.models import UserNotification

VALID_NOTIFICATION_CATEGORIES = {'alarm', 'study', 'group', 'achievement', 'sleep'}

DEFAULT_STARTER_NOTIFICATIONS: tuple[dict[str, str], ...] = (
    {
        'dedup_key': 'seed_alarm_setup_v1',
        'category': 'alarm',
        'title_vi': 'Báo thức buổi sáng sẵn sàng',
        'body_vi': 'Đặt giờ thức dậy phù hợp với lịch học để bắt đầu ngày mới nhẹ nhàng và đúng nhịp.',
        'action_route': '/alarm',
    },
    {
        'dedup_key': 'seed_study_warm_start_v1',
        'category': 'study',
        'title_vi': 'Gợi ý bàn học đầu ngày',
        'body_vi': 'Bắt đầu bằng một câu ngắn đúng môn trọng tâm giúp não vào guồng nhanh hơn.',
        'action_route': '/study',
    },
    {
        'dedup_key': 'seed_group_join_v1',
        'category': 'group',
        'title_vi': 'Học cùng nhóm buổi sáng',
        'body_vi': 'Tạo nhóm hoặc nhập mã mời để hẹn giờ thức dậy và chăm Mầm Sáng cùng bạn bè.',
        'action_route': '/groups',
    },
    {
        'dedup_key': 'seed_achievement_welcome_v1',
        'category': 'achievement',
        'title_vi': 'Chào mừng tới Quán Học Bình Minh',
        'body_vi': 'Mỗi phiên hoàn thành sẽ sáng thêm một dấu mốc trên hành trình ôn tập của bạn.',
        'action_route': '/profile',
    },
    {
        'dedup_key': 'seed_sleep_rhythm_v1',
        'category': 'sleep',
        'title_vi': 'Nhắc nhịp nghỉ buổi tối',
        'body_vi': 'Sau 20:00 nên chuyển sang trà ấm hoặc nước lọc để dễ vào giấc và sáng dậy tỉnh táo.',
        'action_route': '/sleep',
    },
)


def _serialize_notification(row: UserNotification) -> dict[str, Any]:
    created_iso = (
        row.created_at.astimezone(timezone.utc).isoformat()
        if row.created_at is not None
        else datetime.now(timezone.utc).isoformat()
    )
    return {
        'notificationId': row.notification_id,
        'category': row.category,
        'titleVi': row.title_vi,
        'bodyVi': row.body_vi,
        'actionRoute': row.action_route,
        'isRead': bool(row.is_read),
        'createdAt': created_iso,
    }


class NotificationInboxService:
    """Quản lý hộp thư thông báo bền vững theo từng học sinh."""

    def __init__(self, db: Session) -> None:
        self.db = db

    def ensure_starter_notifications(self, user: User) -> int:
        """Tự gieo thông báo hữu ích không trùng lặp trong lần mở hộp thư đầu tiên."""
        existing_count = int(
            self.db.scalar(
                select(func.count(UserNotification.notification_id)).where(
                    UserNotification.user_id == user.id
                )
            )
            or 0
        )
        if existing_count > 0:
            return 0

        existing_keys = set(
            self.db.scalars(
                select(UserNotification.dedup_key).where(UserNotification.user_id == user.id)
            ).all()
        )
        inserted = 0
        for item in DEFAULT_STARTER_NOTIFICATIONS:
            if item['dedup_key'] in existing_keys:
                continue
            self.db.add(
                UserNotification(
                    user_id=user.id,
                    dedup_key=item['dedup_key'],
                    category=item['category'],
                    title_vi=item['title_vi'],
                    body_vi=item['body_vi'],
                    action_route=item['action_route'],
                    is_read=False,
                )
            )
            inserted += 1
        if inserted > 0:
            try:
                self.db.commit()
            except IntegrityError:
                self.db.rollback()
                return 0
        return inserted

    def list_notifications(
        self,
        user: User,
        *,
        unread_only: bool = False,
        category: str | None = None,
        limit: int = 50,
    ) -> dict[str, Any]:
        self.ensure_starter_notifications(user)
        stmt = select(UserNotification).where(UserNotification.user_id == user.id)
        if unread_only:
            stmt = stmt.where(UserNotification.is_read.is_(False))
        if category and category.strip().lower() in VALID_NOTIFICATION_CATEGORIES:
            stmt = stmt.where(UserNotification.category == category.strip().lower())
        stmt = stmt.order_by(UserNotification.created_at.desc(), UserNotification.notification_id.desc()).limit(
            max(1, min(100, int(limit)))
        )
        rows = list(self.db.scalars(stmt).all())
        unread_count = int(
            self.db.scalar(
                select(func.count(UserNotification.notification_id)).where(
                    UserNotification.user_id == user.id,
                    UserNotification.is_read.is_(False),
                )
            )
            or 0
        )
        return {
            'items': [_serialize_notification(r) for r in rows],
            'unreadCount': unread_count,
            'totalReturned': len(rows),
        }

    def mark_read(self, user: User, notification_id: str) -> dict[str, Any]:
        row = self.db.scalar(
            select(UserNotification).where(
                UserNotification.notification_id == notification_id,
                UserNotification.user_id == user.id,
            )
        )
        if row is None:
            raise AppError(404, 'NOTIFICATION_NOT_FOUND', 'Không tìm thấy thông báo này.')
        if not row.is_read:
            row.is_read = True
            self.db.commit()
            self.db.refresh(row)
        unread_count = int(
            self.db.scalar(
                select(func.count(UserNotification.notification_id)).where(
                    UserNotification.user_id == user.id,
                    UserNotification.is_read.is_(False),
                )
            )
            or 0
        )
        return {
            'notification': _serialize_notification(row),
            'unreadCount': unread_count,
        }

    def mark_all_read(self, user: User) -> dict[str, Any]:
        res = self.db.execute(
            update(UserNotification)
            .where(
                UserNotification.user_id == user.id,
                UserNotification.is_read.is_(False),
            )
            .values(is_read=True)
        )
        self.db.commit()
        return {
            'markedCount': int(res.rowcount or 0),
            'unreadCount': 0,
        }

    def create_dedup_notification(
        self,
        *,
        user_id: str,
        dedup_key: str,
        category: str,
        title_vi: str,
        body_vi: str,
        action_route: str = '/',
    ) -> dict[str, Any] | None:
        clean_cat = category.strip().lower()
        if clean_cat not in VALID_NOTIFICATION_CATEGORIES:
            raise AppError(422, 'INVALID_CATEGORY', 'Nhóm thông báo chưa hợp lệ.')
        existing = self.db.scalar(
            select(UserNotification).where(
                UserNotification.user_id == user_id,
                UserNotification.dedup_key == dedup_key,
            )
        )
        if existing is not None:
            return _serialize_notification(existing)
        row = UserNotification(
            user_id=user_id,
            dedup_key=dedup_key[:96],
            category=clean_cat,
            title_vi=title_vi[:120],
            body_vi=body_vi,
            action_route=action_route[:120],
            is_read=False,
        )
        self.db.add(row)
        try:
            self.db.commit()
            self.db.refresh(row)
        except IntegrityError:
            self.db.rollback()
            existing = self.db.scalar(
                select(UserNotification).where(
                    UserNotification.user_id == user_id,
                    UserNotification.dedup_key == dedup_key,
                )
            )
            return _serialize_notification(existing) if existing else None
        return _serialize_notification(row)
