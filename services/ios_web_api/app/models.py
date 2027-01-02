"""Bổ sung ORM models T222 cho `services/ios_web_api` (tách riêng để không xung đột `db.py`)."""

from __future__ import annotations

from datetime import datetime

from sqlalchemy import (
    Boolean,
    DateTime,
    Float,
    ForeignKey,
    Index,
    Integer,
    String,
    Text,
    UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.db import Base, new_uuid, utc_now


class UserNotification(Base):
    """Hộp thư thông báo bền vững cho từng học sinh."""

    __tablename__ = 'user_notifications'
    __table_args__ = (
        UniqueConstraint('user_id', 'dedup_key', name='uq_user_notifications_user_dedup'),
        Index('ix_user_notifications_user_read_created', 'user_id', 'is_read', 'created_at'),
    )

    notification_id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    dedup_key: Mapped[str] = mapped_column(String(96), index=True)
    category: Mapped[str] = mapped_column(String(24), default='study')
    title_vi: Mapped[str] = mapped_column(String(120))
    body_vi: Mapped[str] = mapped_column(Text)
    action_route: Mapped[str] = mapped_column(String(120), default='/')
    is_read: Mapped[bool] = mapped_column(Boolean, default=False, index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class AdaptiveTopicState(Base):
    """Trạng thái độ vững kiến thức theo chủ đề (Shifted-Logistic Elo + FSRS-6 DSR)."""

    __tablename__ = 'adaptive_topic_states'
    __table_args__ = (
        Index('ix_adaptive_topic_states_user_subject', 'user_id', 'subject_code'),
    )

    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), primary_key=True
    )
    subject_code: Mapped[str] = mapped_column(String(32), primary_key=True)
    topic_code: Mapped[str] = mapped_column(String(96), primary_key=True)
    topic_label_vi: Mapped[str] = mapped_column(String(160), default='Chủ đề trọng tâm')
    theta: Mapped[float] = mapped_column(Float, default=1000.0)
    attempts: Mapped[int] = mapped_column(Integer, default=0)
    correct_count: Mapped[int] = mapped_column(Integer, default=0)
    wrong_count: Mapped[int] = mapped_column(Integer, default=0)
    total_hints: Mapped[int] = mapped_column(Integer, default=0)
    avg_response_ms: Mapped[float] = mapped_column(Float, default=0.0)
    last_difficulty: Mapped[float] = mapped_column(Float, default=1000.0)
    stability: Mapped[float] = mapped_column(Float, default=1.0)
    difficulty_fsrs: Mapped[float] = mapped_column(Float, default=5.0)
    reps: Mapped[int] = mapped_column(Integer, default=0)
    lapses: Mapped[int] = mapped_column(Integer, default=0)
    last_reviewed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True, default=None
    )
    next_review_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True, default=None
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class UserGameProgress(Base):
    """Lưu tiến độ Quán Học Bình Minh: Boss đã hạ, trận Boss đang mở, nhiệm vụ đã nhận & cốt truyện."""

    __tablename__ = 'user_game_progress'

    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), primary_key=True
    )
    boss_wins: Mapped[int] = mapped_column(Integer, default=0)
    boss_attempts: Mapped[int] = mapped_column(Integer, default=0)
    best_combo: Mapped[int] = mapped_column(Integer, default=0)
    focus_sessions_completed: Mapped[int] = mapped_column(Integer, default=0)
    claimed_quests_json: Mapped[str] = mapped_column(Text, default='[]')
    active_battle_json: Mapped[str | None] = mapped_column(Text, nullable=True, default=None)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class UserEquippedTitle(Base):
    """Danh hiệu Tuần / Tháng đang đeo trên Hồ sơ và Quán học."""

    __tablename__ = 'user_equipped_titles'

    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), primary_key=True
    )
    title_id: Mapped[str] = mapped_column(String(64))
    title_name_vi: Mapped[str] = mapped_column(String(96))
    period: Mapped[str] = mapped_column(String(16), default='weekly')
    equipped_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
