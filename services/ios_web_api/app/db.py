from __future__ import annotations

from datetime import datetime, timezone
from typing import Generator
import uuid

from sqlalchemy import (
    Boolean,
    DateTime,
    Engine,
    Float,
    ForeignKey,
    Index,
    Integer,
    JSON,
    String,
    Text,
    UniqueConstraint,
    create_engine,
)
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column, sessionmaker

from app.config import IosWebApiSettings


def utc_now() -> datetime:
    return datetime.now(timezone.utc)


def new_uuid() -> str:
    return str(uuid.uuid4())


class Base(DeclarativeBase):
    pass


def build_engine(cfg: IosWebApiSettings) -> Engine:
    if cfg.is_sqlite:
        return create_engine(
            cfg.database_url,
            connect_args={'check_same_thread': False},
            future=True,
        )
    return create_engine(
        cfg.database_url,
        pool_pre_ping=True,
        pool_size=10,
        max_overflow=20,
        pool_recycle=1800,
        future=True,
    )


def create_session_factory(engine: Engine) -> sessionmaker[Session]:
    return sessionmaker(bind=engine, autoflush=False, autocommit=False, expire_on_commit=False)


def db_session_dependency(factory: sessionmaker[Session]) -> Generator[Session, None, None]:
    session = factory()
    try:
        yield session
    finally:
        session.close()


# --- Shared PostgreSQL ORM Tables (1:1 compatible with Android `services/api`) ---


class User(Base):
    __tablename__ = 'users'

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_uuid)
    auth_subject: Mapped[str] = mapped_column(String(128), unique=True, index=True)
    alias: Mapped[str] = mapped_column(String(80), default='Học sinh MindClock')
    grade_band: Mapped[str] = mapped_column(String(40), default='Lớp 12', index=True)
    selected_subjects_json: Mapped[list[str]] = mapped_column(
        JSON, default=lambda: ['TOAN', 'NGU_VAN', 'TIENG_ANH']
    )
    goal_label: Mapped[str] = mapped_column(String(120), default='Ôn tập hằng ngày')
    locale: Mapped[str] = mapped_column(String(16), default='vi-VN')
    time_zone: Mapped[str] = mapped_column(String(64), default='Asia/Ho_Chi_Minh')
    consent_version: Mapped[str] = mapped_column(String(32), default='2026-11')
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class LocalAuthAccount(Base):
    __tablename__ = 'local_auth_accounts'

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), unique=True, index=True
    )
    email: Mapped[str] = mapped_column(String(254), unique=True, index=True)
    password_hash: Mapped[str] = mapped_column(String(256))
    email_verified_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True, default=None
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class EmailOtpCode(Base):
    __tablename__ = 'email_otp_codes'

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    email: Mapped[str] = mapped_column(String(254), index=True)
    purpose: Mapped[str] = mapped_column(String(32), index=True)
    code_hash: Mapped[str] = mapped_column(String(128))
    attempts: Mapped[int] = mapped_column(Integer, default=0)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    consumed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True, default=None
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class Alarm(Base):
    __tablename__ = 'alarms'

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    local_time: Mapped[str] = mapped_column(String(8))
    time_zone: Mapped[str] = mapped_column(String(64), default='Asia/Ho_Chi_Minh')
    weekdays_json: Mapped[list[int]] = mapped_column(JSON, default=list)
    enabled: Mapped[bool] = mapped_column(Boolean, default=True)
    challenge_mode: Mapped[str] = mapped_column(String(24), default='short_review')
    snooze_minutes: Mapped[int | None] = mapped_column(Integer, nullable=True)
    revision: Mapped[int] = mapped_column(Integer, default=1)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class IosAlarmSyncState(Base):
    __tablename__ = 'ios_alarm_sync_states'
    __table_args__ = (
        UniqueConstraint('user_id', 'alarm_id', name='uq_ios_alarm_sync_user_alarm'),
        Index('ix_ios_alarm_sync_user_status', 'user_id', 'sync_status'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    alarm_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('alarms.id', ondelete='CASCADE'), index=True
    )
    shortcut_name: Mapped[str] = mapped_column(String(80), default='MindClock_Alarm')
    sync_status: Mapped[str] = mapped_column(String(24), default='not_installed')
    last_shortcut_payload: Mapped[str] = mapped_column(String(255), default='')
    last_triggered_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    confirmed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class TimetableSlot(Base):
    __tablename__ = 'timetable_slots'
    __table_args__ = (
        UniqueConstraint('user_id', 'weekday', 'position', name='uq_timetable_slot'),
    )

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    weekday: Mapped[int] = mapped_column(Integer)
    subject_code: Mapped[str] = mapped_column(String(32))
    topic_id: Mapped[str] = mapped_column(String(64), default='')
    position: Mapped[int] = mapped_column(Integer, default=0)


class Question(Base):
    __tablename__ = 'questions'

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    subject_code: Mapped[str] = mapped_column(String(32), index=True)
    grade_band: Mapped[str] = mapped_column(String(40), index=True)
    topic_id: Mapped[str] = mapped_column(String(64), index=True)
    difficulty: Mapped[int] = mapped_column(Integer, default=1)
    prompt: Mapped[str] = mapped_column(Text)
    answer_spec_json: Mapped[dict] = mapped_column(JSON, default=dict)
    reasoning_prompt_vi: Mapped[str] = mapped_column(
        Text, default='Viết ngắn gọn 1–2 bước bạn đã làm.'
    )
    rubric_json: Mapped[dict] = mapped_column(JSON, default=dict)
    rubric_revision: Mapped[int] = mapped_column(Integer, default=1)
    status: Mapped[str] = mapped_column(String(24), default='published', index=True)
    source_type: Mapped[str] = mapped_column(String(32), default='approved_bank', index=True)
    target_user_id: Mapped[str | None] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), nullable=True, index=True
    )
    model_version: Mapped[str | None] = mapped_column(String(64), nullable=True)
    revision: Mapped[int] = mapped_column(Integer, default=1)
    approved_by: Mapped[str | None] = mapped_column(String(64), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class EvolvingFirestoreDoc(Base):
    __tablename__ = 'evolving_firestore_docs'
    __table_args__ = (
        UniqueConstraint('collection_name', 'doc_id', name='uq_evolving_fs_col_doc'),
    )

    id: Mapped[str] = mapped_column(String(96), primary_key=True, default=new_uuid)
    collection_name: Mapped[str] = mapped_column(String(48), index=True)
    doc_id: Mapped[str] = mapped_column(String(96), index=True)
    subject: Mapped[str] = mapped_column(String(32), default='', index=True)
    grade: Mapped[str] = mapped_column(String(16), default='', index=True)
    topic: Mapped[str] = mapped_column(String(96), default='', index=True)
    status: Mapped[str] = mapped_column(String(32), default='ACTIVE', index=True)
    exam_year: Mapped[int] = mapped_column(Integer, default=0, index=True)
    attempt_count: Mapped[int] = mapped_column(Integer, default=0)
    correct_count: Mapped[int] = mapped_column(Integer, default=0)
    payload_json: Mapped[dict] = mapped_column(JSON, default=dict)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class AlarmSession(Base):
    __tablename__ = 'alarm_sessions'
    __table_args__ = (
        UniqueConstraint('user_id', 'local_session_id', name='uq_alarm_session_local'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    alarm_id: Mapped[str] = mapped_column(String(64))
    local_session_id: Mapped[str] = mapped_column(String(64))
    question_id: Mapped[str] = mapped_column(String(64))
    question_revision: Mapped[int] = mapped_column(Integer, default=1)
    local_date: Mapped[str] = mapped_column(String(16))
    time_zone: Mapped[str] = mapped_column(String(64), default='Asia/Ho_Chi_Minh')
    state: Mapped[str] = mapped_column(String(32), default='active')
    version: Mapped[int] = mapped_column(Integer, default=1)
    wrong_attempts: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class Attempt(Base):
    __tablename__ = 'attempts'
    __table_args__ = (
        UniqueConstraint('session_id', 'client_attempt_id', name='uq_attempt_client'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    session_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('alarm_sessions.id', ondelete='CASCADE'), index=True
    )
    client_attempt_id: Mapped[str] = mapped_column(String(64))
    kind: Mapped[str] = mapped_column(String(16), default='text')
    grade_status: Mapped[str] = mapped_column(String(16))
    feedback_json: Mapped[dict] = mapped_column(JSON, default=dict)
    rubric_revision: Mapped[int] = mapped_column(Integer, default=1)
    model_version: Mapped[str] = mapped_column(String(64), default='deterministic-validator')
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class XpLedger(Base):
    __tablename__ = 'xp_ledger'
    __table_args__ = (
        UniqueConstraint(
            'user_id', 'source_type', 'source_id', 'reason',
            name='uq_xp_ledger_idempotent',
        ),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    source_type: Mapped[str] = mapped_column(String(32))
    source_id: Mapped[str] = mapped_column(String(64))
    reason: Mapped[str] = mapped_column(String(48))
    delta: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class UserWallet(Base):
    __tablename__ = 'user_wallets'

    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), primary_key=True
    )
    coins: Mapped[int] = mapped_column(Integer, default=30)
    stars: Mapped[int] = mapped_column(Integer, default=0)
    break_tickets: Mapped[int] = mapped_column(Integer, default=0)
    streak_shields: Mapped[int] = mapped_column(Integer, default=0)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class WalletLedger(Base):
    __tablename__ = 'wallet_ledgers'
    __table_args__ = (
        UniqueConstraint('user_id', 'idempotency_key', name='uq_wallet_ledger_idemp'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    currency: Mapped[str] = mapped_column(String(24))
    delta: Mapped[int] = mapped_column(Integer)
    reason: Mapped[str] = mapped_column(String(160))
    source_type: Mapped[str] = mapped_column(String(32), default='system')
    source_id: Mapped[str] = mapped_column(String(64), default='')
    idempotency_key: Mapped[str] = mapped_column(String(96))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class TopicProgress(Base):
    __tablename__ = 'topic_progress'

    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), primary_key=True
    )
    topic_id: Mapped[str] = mapped_column(String(64), primary_key=True)
    subject_code: Mapped[str] = mapped_column(String(32), default='TOAN')
    attempts: Mapped[int] = mapped_column(Integer, default=0)
    correct: Mapped[int] = mapped_column(Integer, default=0)
    next_review_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class IdempotencyRecord(Base):
    __tablename__ = 'idempotency_records'
    __table_args__ = (
        UniqueConstraint('user_id', 'route', 'key', name='uq_idempotency_user_route_key'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    route: Mapped[str] = mapped_column(String(120))
    key: Mapped[str] = mapped_column(String(120))
    payload_hash: Mapped[str] = mapped_column(String(64))
    response_json: Mapped[dict] = mapped_column(JSON, default=dict)
    status_code: Mapped[int] = mapped_column(Integer, default=200)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class CommitmentGroup(Base):
    __tablename__ = 'commitment_groups'

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    owner_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    group_code: Mapped[str] = mapped_column(String(12), unique=True, index=True)
    name: Mapped[str] = mapped_column(String(60))
    time_zone: Mapped[str] = mapped_column(String(64), default='Asia/Ho_Chi_Minh')
    pet_key: Mapped[str] = mapped_column(String(24), default='mam')
    pet_name: Mapped[str] = mapped_column(String(40), default='Mầm')
    progression_version: Mapped[str] = mapped_column(
        String(32), default='pet-progression-v0.1'
    )
    max_members: Mapped[int] = mapped_column(Integer, default=4)
    status: Mapped[str] = mapped_column(String(16), default='active', index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class CommitmentGroupMember(Base):
    __tablename__ = 'commitment_group_members'
    __table_args__ = (
        UniqueConstraint('group_id', 'user_id', name='uq_commitment_group_member'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    group_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('commitment_groups.id', ondelete='CASCADE'), index=True
    )
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    role: Mapped[str] = mapped_column(String(16), default='member')
    status: Mapped[str] = mapped_column(String(16), default='active', index=True)
    is_primary: Mapped[bool] = mapped_column(Boolean, default=False)
    joined_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    left_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)


class CommitmentGroupInvite(Base):
    __tablename__ = 'commitment_group_invites'

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    group_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('commitment_groups.id', ondelete='CASCADE'), index=True
    )
    inviter_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    recipient_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    status: Mapped[str] = mapped_column(String(16), default='pending', index=True)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    responded_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class CommitmentPetCare(Base):
    __tablename__ = 'commitment_pet_care'
    __table_args__ = (
        UniqueConstraint(
            'group_id', 'user_id', 'local_date', 'care_kind',
            name='uq_commitment_pet_daily_care',
        ),
        UniqueConstraint(
            'group_id', 'source_type', 'source_id', name='uq_commitment_pet_source'
        ),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    group_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('commitment_groups.id', ondelete='CASCADE'), index=True
    )
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    local_date: Mapped[str] = mapped_column(String(10), index=True)
    care_kind: Mapped[str] = mapped_column(String(24), default='morning_challenge')
    source_type: Mapped[str] = mapped_column(String(32), default='alarm_session')
    source_id: Mapped[str] = mapped_column(String(64))
    xp_delta: Mapped[int] = mapped_column(Integer, default=20)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class GroupStudySchedule(Base):
    __tablename__ = 'group_study_schedules'
    __table_args__ = (
        Index('ix_group_study_schedules_group_status', 'group_id', 'status', 'local_time'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    group_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('commitment_groups.id', ondelete='CASCADE'), index=True
    )
    creator_user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    local_time: Mapped[str] = mapped_column(String(8))
    time_zone: Mapped[str] = mapped_column(String(64), default='Asia/Ho_Chi_Minh')
    weekdays_json: Mapped[list[int]] = mapped_column(
        JSON, default=lambda: [1, 2, 3, 4, 5, 6, 7]
    )
    subject_code: Mapped[str] = mapped_column(String(32), default='TOAN')
    label: Mapped[str] = mapped_column(String(120), default='Hẹn học nhóm')
    stake_coins: Mapped[int] = mapped_column(Integer, default=20)
    pot_total_coins: Mapped[int] = mapped_column(Integer, default=0)
    status: Mapped[str] = mapped_column(String(16), default='active', index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class GroupStudyScheduleMember(Base):
    __tablename__ = 'group_study_schedule_members'
    __table_args__ = (
        UniqueConstraint('schedule_id', 'user_id', name='uq_group_schedule_member'),
        Index('ix_group_schedule_member_user_decision', 'user_id', 'decision'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    schedule_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('group_study_schedules.id', ondelete='CASCADE'), index=True
    )
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    decision: Mapped[str] = mapped_column(String(16), default='pending')
    linked_alarm_id: Mapped[str | None] = mapped_column(
        String(36), ForeignKey('alarms.id', ondelete='SET NULL'), nullable=True
    )
    ios_sync_status: Mapped[str] = mapped_column(String(24), default='not_installed')
    staked_coins: Mapped[int] = mapped_column(Integer, default=0)
    reward_claimed_date: Mapped[str | None] = mapped_column(String(10), nullable=True)
    last_completed_date: Mapped[str | None] = mapped_column(String(10), nullable=True)
    responded_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class FocusShiftSession(Base):
    __tablename__ = 'focus_shift_sessions'
    __table_args__ = (
        Index('ix_focus_shift_user_state', 'user_id', 'state', 'started_at'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    subject_code: Mapped[str] = mapped_column(String(32), default='TOAN', index=True)
    topic_id: Mapped[str] = mapped_column(String(64), default='general', index=True)
    topic_label_vi: Mapped[str] = mapped_column(String(120), default='Ôn tập trọng tâm')
    planned_minutes: Mapped[int] = mapped_column(Integer, default=25)
    state: Mapped[str] = mapped_column(String(24), default='running', index=True)
    question_ids_json: Mapped[list[str]] = mapped_column(JSON, default=list)
    checkout_started_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    checkout_deadline_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    correct_count: Mapped[int] = mapped_column(Integer, default=0)
    awarded_minutes: Mapped[int] = mapped_column(Integer, default=0)
    awarded_coins: Mapped[int] = mapped_column(Integer, default=0)
    started_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    completed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )


class GroupMistakeBounty(Base):
    __tablename__ = 'group_mistake_bounties'
    __table_args__ = (
        Index('ix_group_mistake_bounties_group_status', 'group_id', 'status', 'created_at'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    group_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('commitment_groups.id', ondelete='CASCADE'), index=True
    )
    author_user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    rescuer_user_id: Mapped[str | None] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='SET NULL'), nullable=True, index=True
    )
    subject_code: Mapped[str] = mapped_column(String(32), default='TOAN')
    topic_label_vi: Mapped[str] = mapped_column(String(120), default='Câu hỏi cần gỡ rối')
    question_id: Mapped[str] = mapped_column(String(96))
    prompt_excerpt: Mapped[str] = mapped_column(Text)
    question_payload_json: Mapped[dict] = mapped_column(JSON, default=dict)
    rescuer_note_vi: Mapped[str] = mapped_column(Text, default='')
    reward_coins: Mapped[int] = mapped_column(Integer, default=15)
    status: Mapped[str] = mapped_column(String(16), default='open', index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    rescued_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )


class WebAuthHandoff(Base):
    __tablename__ = 'web_auth_handoffs'

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    code_hash: Mapped[str] = mapped_column(String(64), unique=True, index=True)
    token_hash: Mapped[str] = mapped_column(String(64), unique=True, index=True)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    consumed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class ExamMatrix(Base):
    """Read-only mirror of `services/api` `exam_matrices` for wake-alarm prioritization."""

    __tablename__ = 'exam_matrices'
    __table_args__ = (
        Index('ix_exam_matrices_owner_scope', 'owner_user_id', 'scope', 'status'),
        Index('ix_exam_matrices_group_status', 'group_id', 'status'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    owner_user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE')
    )
    group_id: Mapped[str | None] = mapped_column(
        String(64), ForeignKey('commitment_groups.id', ondelete='SET NULL'), nullable=True
    )
    parent_matrix_id: Mapped[str | None] = mapped_column(String(64), nullable=True)
    scope: Mapped[str] = mapped_column(String(24), default='personal')
    track_key: Mapped[str] = mapped_column(String(96), default='L12:TOAN')
    subject_code: Mapped[str] = mapped_column(String(32), default='TOAN')
    grade_level: Mapped[str] = mapped_column(String(24), default='Lớp 12')
    title_vi: Mapped[str] = mapped_column(String(200), default='Ma trận ôn tập')
    exam_date: Mapped[str | None] = mapped_column(String(16), nullable=True)
    source_kind: Mapped[str] = mapped_column(String(24), default='text')
    source_file_name: Mapped[str] = mapped_column(String(160), default='')
    source_text: Mapped[str] = mapped_column(Text, default='')
    source_cleaned_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    alignment_score: Mapped[int] = mapped_column(Integer, default=0)
    status: Mapped[str] = mapped_column(String(24), default='draft')
    confirmed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class ExamMatrixCell(Base):
    """Read-only mirror of `services/api` `exam_matrix_cells` for wake-alarm prioritization."""

    __tablename__ = 'exam_matrix_cells'
    __table_args__ = (
        Index('ix_exam_matrix_cells_matrix_order', 'matrix_id', 'order_index'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    matrix_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('exam_matrices.id', ondelete='CASCADE')
    )
    order_index: Mapped[int] = mapped_column(Integer, default=0)
    topic_id: Mapped[str] = mapped_column(String(96), default='general')
    topic_title_vi: Mapped[str] = mapped_column(String(220))
    weight_points: Mapped[float] = mapped_column(Float, default=1.0)
    question_quota: Mapped[int] = mapped_column(Integer, default=2)
    difficulty_band: Mapped[str] = mapped_column(String(16), default='medium')
    verify_state: Mapped[str] = mapped_column(String(24), default='needs_review')
    user_confirmed: Mapped[bool] = mapped_column(Boolean, default=False)
    armor_hp: Mapped[int] = mapped_column(Integer, default=30)
    armor_remaining: Mapped[int] = mapped_column(Integer, default=30)
    attempts_count: Mapped[int] = mapped_column(Integer, default=0)
    correct_count: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
