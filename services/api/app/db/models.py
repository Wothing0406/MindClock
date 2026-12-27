from datetime import datetime, timezone
import uuid

from sqlalchemy import (
    Boolean,
    DateTime,
    Float,
    ForeignKey,
    Index,
    Integer,
    JSON,
    String,
    Text,
    UniqueConstraint,
    text,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


def utc_now() -> datetime:
    return datetime.now(timezone.utc)


def new_uuid() -> str:
    return str(uuid.uuid4())


class User(Base):
    __tablename__ = 'users'

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_uuid)
    auth_subject: Mapped[str] = mapped_column(String(128), unique=True, index=True)
    alias: Mapped[str] = mapped_column(String(80), default='Học sinh MindClock')
    grade_band: Mapped[str] = mapped_column(String(40), default='Lớp 11', index=True)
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
    __table_args__ = (
        Index(
            'ix_questions_bank_lookup',
            'status',
            'grade_band',
            'subject_code',
            'topic_id',
            'difficulty',
        ),
    )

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
    # `published` (ngân hàng đã duyệt cho XP) hoặc `draft` (câu cá nhân hóa do AI tạo, 0 XP)
    status: Mapped[str] = mapped_column(String(24), default='published', index=True)
    source_type: Mapped[str] = mapped_column(
        String(32), default='approved_bank', index=True
    )
    target_user_id: Mapped[str | None] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), nullable=True, index=True
    )
    model_version: Mapped[str | None] = mapped_column(String(64), nullable=True)
    revision: Mapped[int] = mapped_column(Integer, default=1)
    approved_by: Mapped[str | None] = mapped_column(String(64), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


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


class StudySession(Base):
    __tablename__ = 'study_sessions'
    __table_args__ = (
        UniqueConstraint('user_id', 'client_session_id', name='uq_study_client_session'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    client_session_id: Mapped[str] = mapped_column(String(64))
    task_title: Mapped[str] = mapped_column(String(160))
    subject_code: Mapped[str | None] = mapped_column(String(32), nullable=True)
    grade_band: Mapped[str | None] = mapped_column(String(40), nullable=True)
    target_minutes: Mapped[int] = mapped_column(Integer, default=25)
    focus_level: Mapped[str] = mapped_column(String(24), default='standard')
    state: Mapped[str] = mapped_column(String(24), default='active')
    elapsed_wall_seconds: Mapped[int] = mapped_column(Integer, default=0)
    in_app_focus_seconds: Mapped[int] = mapped_column(Integer, default=0)
    notes_done: Mapped[str] = mapped_column(Text, default='')
    notes_stuck: Mapped[str] = mapped_column(Text, default='')
    started_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    ended_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class XpLedger(Base):
    __tablename__ = 'xp_ledger'
    __table_args__ = (
        UniqueConstraint(
            'user_id',
            'source_type',
            'source_id',
            'reason',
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


class ConsentEvent(Base):
    __tablename__ = 'consent_events'

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    scope: Mapped[str] = mapped_column(String(48), index=True)
    version: Mapped[str] = mapped_column(String(32), default='2026-11')
    granted: Mapped[bool] = mapped_column(Boolean, default=False)
    occurred_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


# --- CÁC BẢNG ĐẤU TRƯỜNG SOLO 1V1 (T038) ---


class MatchQueue(Base):
    __tablename__ = 'match_queue'

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), unique=True, index=True
    )
    champion_id: Mapped[str] = mapped_column(String(32))
    subject_code: Mapped[str] = mapped_column(String(32), index=True)
    grade_band: Mapped[str] = mapped_column(String(40), index=True)
    curriculum: Mapped[str] = mapped_column(String(32), default='gdpt_2018')
    queued_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class Match(Base):
    __tablename__ = 'matches'

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    mode: Mapped[str] = mapped_column(String(24), default='duel_1v1', index=True)
    subject_code: Mapped[str] = mapped_column(String(32), index=True)
    grade_band: Mapped[str] = mapped_column(String(40), index=True)
    curriculum: Mapped[str] = mapped_column(String(32), default='gdpt_2018')
    status: Mapped[str] = mapped_column(String(24), default='in_progress', index=True)
    rule_version: Mapped[str] = mapped_column(String(32), default='solo-three-v0.1')
    current_round: Mapped[int] = mapped_column(Integer, default=1)
    secret_round_no: Mapped[int] = mapped_column(Integer, default=3)
    winner_user_id: Mapped[str | None] = mapped_column(String(36), nullable=True)
    finish_reason: Mapped[str | None] = mapped_column(String(32), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class MatchPlayer(Base):
    __tablename__ = 'match_players'
    __table_args__ = (
        UniqueConstraint('match_id', 'user_id', name='uq_match_player'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    match_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('matches.id', ondelete='CASCADE'), index=True
    )
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    champion_id: Mapped[str] = mapped_column(String(32))
    hp: Mapped[int] = mapped_column(Integer, default=100)
    armor: Mapped[int] = mapped_column(Integer, default=50)
    ward: Mapped[int] = mapped_column(Integer, default=0)
    qi: Mapped[int] = mapped_column(Integer, default=0)
    skill_1_used: Mapped[bool] = mapped_column(Boolean, default=False)
    skill_2_used: Mapped[bool] = mapped_column(Boolean, default=False)
    consecutive_correct: Mapped[int] = mapped_column(Integer, default=0)
    passive_triggers: Mapped[int] = mapped_column(Integer, default=0)
    passive_pending_ward: Mapped[int] = mapped_column(Integer, default=0)
    buff_next_basic: Mapped[int] = mapped_column(Integer, default=0)
    penalty_next_basic: Mapped[int] = mapped_column(Integer, default=0)


class MatchRound(Base):
    __tablename__ = 'match_rounds'
    __table_args__ = (
        UniqueConstraint('match_id', 'round_no', name='uq_match_round_no'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    match_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('matches.id', ondelete='CASCADE'), index=True
    )
    round_no: Mapped[int] = mapped_column(Integer)
    question_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('questions.id', ondelete='RESTRICT')
    )
    question_revision: Mapped[int] = mapped_column(Integer, default=1)
    rubric_revision: Mapped[int] = mapped_column(Integer, default=1)
    prompt: Mapped[str] = mapped_column(Text)
    reasoning_prompt_vi: Mapped[str] = mapped_column(Text)
    rubric_json: Mapped[dict] = mapped_column(JSON, default=dict)
    deadline_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    state: Mapped[str] = mapped_column(String(24), default='answering')  # answering, action_window, settled, void


class RoundSubmission(Base):
    __tablename__ = 'round_submissions'
    __table_args__ = (
        UniqueConstraint('match_id', 'round_no', 'user_id', name='uq_round_submission'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    match_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('matches.id', ondelete='CASCADE'), index=True
    )
    round_no: Mapped[int] = mapped_column(Integer)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    answer_text: Mapped[str] = mapped_column(String(255))
    reasoning_text: Mapped[str] = mapped_column(Text)
    grade_status: Mapped[str] = mapped_column(String(24))  # correct, incorrect, uncertain, timeout
    feedback_vi: Mapped[str] = mapped_column(String(255), default='')
    submitted_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class RoundAction(Base):
    __tablename__ = 'round_actions'
    __table_args__ = (
        UniqueConstraint('match_id', 'round_no', 'user_id', name='uq_round_action'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    match_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('matches.id', ondelete='CASCADE'), index=True
    )
    round_no: Mapped[int] = mapped_column(Integer)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    action_type: Mapped[str] = mapped_column(String(24), default='basic')
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class MatchEvent(Base):
    __tablename__ = 'match_events'
    __table_args__ = (
        UniqueConstraint('match_id', 'sequence', name='uq_match_event_sequence'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    match_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('matches.id', ondelete='CASCADE'), index=True
    )
    sequence: Mapped[int] = mapped_column(Integer)
    event_type: Mapped[str] = mapped_column(String(48))
    payload_json: Mapped[dict] = mapped_column(JSON, default=dict)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class UserCommunityProfile(Base):
    __tablename__ = 'user_community_profiles'

    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), primary_key=True
    )
    avatar_id: Mapped[str] = mapped_column(String(40), default='avatar_sunrise')
    study_level: Mapped[str] = mapped_column(String(24), default='basic')
    equipped_title_id: Mapped[str | None] = mapped_column(String(48), nullable=True, default=None)
    equipped_badge_id: Mapped[str] = mapped_column(String(48), default='tan_binh')
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class FriendRequest(Base):
    __tablename__ = 'friend_requests'
    __table_args__ = (
        UniqueConstraint('sender_id', 'receiver_id', name='uq_friend_request_pair'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    sender_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    receiver_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    status: Mapped[str] = mapped_column(String(16), default='pending', index=True)
    message_vi: Mapped[str] = mapped_column(String(160), default='')
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class Friendship(Base):
    __tablename__ = 'friendships'
    __table_args__ = (
        UniqueConstraint('user_a_id', 'user_b_id', name='uq_friendship_pair'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_a_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    user_b_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class UserBlock(Base):
    __tablename__ = 'user_blocks'
    __table_args__ = (
        UniqueConstraint('blocker_id', 'blocked_id', name='uq_user_block_pair'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    blocker_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    blocked_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    reason: Mapped[str] = mapped_column(String(120), default='')
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class StudyRoom(Base):
    __tablename__ = 'study_rooms'

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    owner_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    room_code: Mapped[str] = mapped_column(String(12), unique=True, index=True)
    title: Mapped[str] = mapped_column(String(80))
    subject_code: Mapped[str] = mapped_column(String(32), index=True)
    grade_band: Mapped[str] = mapped_column(String(40), index=True)
    target_level: Mapped[str] = mapped_column(String(24), default='basic')
    visibility: Mapped[str] = mapped_column(String(16), default='public', index=True)
    max_members: Mapped[int] = mapped_column(Integer, default=4)
    ai_companion_enabled: Mapped[bool] = mapped_column(Boolean, default=True)
    status: Mapped[str] = mapped_column(String(16), default='waiting', index=True)
    expires_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True, index=True
    )
    last_heartbeat_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True, index=True, default=utc_now
    )
    closed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class StudyRoomMember(Base):
    __tablename__ = 'study_room_members'
    __table_args__ = (
        UniqueConstraint('room_id', 'user_id', name='uq_study_room_member'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    room_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('study_rooms.id', ondelete='CASCADE'), index=True
    )
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    role: Mapped[str] = mapped_column(String(16), default='member')
    mic_enabled: Mapped[bool] = mapped_column(Boolean, default=False)
    cam_enabled: Mapped[bool] = mapped_column(Boolean, default=False)
    status_note: Mapped[str] = mapped_column(String(80), default='Đang tập trung')
    joined_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    last_heartbeat_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True, default=utc_now
    )
    left_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)


class StudyRoomInvite(Base):
    __tablename__ = 'study_room_invites'

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    room_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('study_rooms.id', ondelete='CASCADE'), index=True
    )
    created_by_user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    token_hash: Mapped[str] = mapped_column(String(64), unique=True, index=True)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    max_uses: Mapped[int] = mapped_column(Integer, default=8)
    use_count: Mapped[int] = mapped_column(Integer, default=0)
    revoked_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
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
        Index(
            'uq_commitment_primary_per_user',
            'user_id',
            unique=True,
            postgresql_where=text("status = 'active' AND is_primary = true"),
            sqlite_where=text("status = 'active' AND is_primary = 1"),
        ),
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


class CommitmentGroupJoinRequest(Base):
    __tablename__ = 'commitment_group_join_requests'
    __table_args__ = (
        UniqueConstraint('group_id', 'user_id', name='uq_commitment_join_request'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    group_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('commitment_groups.id', ondelete='CASCADE'), index=True
    )
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    status: Mapped[str] = mapped_column(String(16), default='pending', index=True)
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
    care_kind: Mapped[str] = mapped_column(String(24), default='study_care')
    source_type: Mapped[str] = mapped_column(String(32), default='study_session')
    source_id: Mapped[str] = mapped_column(String(64))
    xp_delta: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class LocalAuthAccount(Base):
    __tablename__ = 'local_auth_accounts'

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36),
        ForeignKey('users.id', ondelete='CASCADE'),
        unique=True,
        index=True,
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
    __table_args__ = (
        Index('ix_email_otp_email_purpose_created', 'email', 'purpose', 'created_at'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    email: Mapped[str] = mapped_column(String(254))
    purpose: Mapped[str] = mapped_column(String(32))
    code_hash: Mapped[str] = mapped_column(String(128))
    attempts: Mapped[int] = mapped_column(Integer, default=0)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    consumed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True, default=None
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class DailyReport(Base):
    __tablename__ = 'daily_reports'
    __table_args__ = (
        UniqueConstraint('user_id', 'local_date', name='uq_daily_report_user_date'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    local_date: Mapped[str] = mapped_column(String(10), index=True)
    study_minutes: Mapped[int] = mapped_column(Integer, default=0)
    tasks_completed: Mapped[int] = mapped_column(Integer, default=0)
    challenge_completed: Mapped[bool] = mapped_column(Boolean, default=False)
    feeling: Mapped[str] = mapped_column(String(24), default='steady')
    reflection_note: Mapped[str] = mapped_column(Text, default='')
    xp_awarded: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class SubjectMemory(Base):
    __tablename__ = 'subject_memories'
    __table_args__ = (
        UniqueConstraint('user_id', 'subject_code', name='uq_subject_memory_user_subject'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    subject_code: Mapped[str] = mapped_column(String(32), index=True)
    grade_level: Mapped[str] = mapped_column(String(24), default='Lớp 11')
    current_week: Mapped[int] = mapped_column(Integer, default=12)
    current_chapter: Mapped[str] = mapped_column(String(160), default='')
    current_topic: Mapped[str] = mapped_column(String(160), default='')
    mastery_score: Mapped[int] = mapped_column(Integer, default=50)
    attempts_count: Mapped[int] = mapped_column(Integer, default=0)
    correct_count: Mapped[int] = mapped_column(Integer, default=0)
    last_practiced_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class CommitmentGroupBusyDay(Base):
    __tablename__ = 'commitment_group_busy_days'
    __table_args__ = (
        UniqueConstraint('group_id', 'user_id', 'local_date', name='uq_group_busy_user_date'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    group_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('commitment_groups.id', ondelete='CASCADE'), index=True
    )
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    local_date: Mapped[str] = mapped_column(String(10), index=True)
    month_key: Mapped[str] = mapped_column(String(7), index=True)
    reason: Mapped[str] = mapped_column(String(64), default='busy')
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
        Index('ix_wallet_ledgers_user_created', 'user_id', 'created_at'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE')
    )
    currency: Mapped[str] = mapped_column(String(24))
    delta: Mapped[int] = mapped_column(Integer)
    reason: Mapped[str] = mapped_column(String(160))
    source_type: Mapped[str] = mapped_column(String(32), default='system')
    source_id: Mapped[str] = mapped_column(String(64), default='')
    idempotency_key: Mapped[str] = mapped_column(String(96))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class EvolvingFirestoreDoc(Base):
    """Bảng lưu trữ đồng bộ Dual-Store cho 4 Firestore collections tiến hóa theo năm (`T136`):
    - `vnhsge_templates`
    - `curriculum_pacing` (`latest` & snapshots theo tuần)
    - `exam_blueprints` (`{target_exam_year}`)
    - `generated_questions` (`ACTIVE` | `ARCHIVED_EASY`, `attemptCount`, `correctCount`)
    """

    __tablename__ = 'evolving_firestore_docs'
    __table_args__ = (
        UniqueConstraint('collection_name', 'doc_id', name='uq_evolving_fs_col_doc'),
        Index(
            'ix_evolving_fs_lookup',
            'collection_name',
            'subject',
            'grade',
            'topic',
            'status',
        ),
        Index(
            'ix_evolving_fs_quality_sweep',
            'collection_name',
            'status',
            'attempt_count',
        ),
    )

    id: Mapped[str] = mapped_column(String(96), primary_key=True, default=new_uuid)
    collection_name: Mapped[str] = mapped_column(String(48))
    doc_id: Mapped[str] = mapped_column(String(96))
    subject: Mapped[str] = mapped_column(String(32), default='')
    grade: Mapped[str] = mapped_column(String(16), default='')
    topic: Mapped[str] = mapped_column(String(96), default='')
    status: Mapped[str] = mapped_column(String(32), default='ACTIVE')
    exam_year: Mapped[int] = mapped_column(Integer, default=0)
    attempt_count: Mapped[int] = mapped_column(Integer, default=0)
    correct_count: Mapped[int] = mapped_column(Integer, default=0)
    payload_json: Mapped[dict] = mapped_column(JSON, default=dict)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class IosAlarmSyncState(Base):
    """Trạng thái đồng bộ từng báo thức với ứng dụng Đồng hồ mặc định trên iPhone qua Phím tắt (`T153`)."""

    __tablename__ = 'ios_alarm_sync_states'
    __table_args__ = (
        UniqueConstraint('user_id', 'alarm_id', name='uq_ios_alarm_sync_user_alarm'),
        Index('ix_ios_alarm_sync_user_status', 'user_id', 'sync_status'),
        Index('ix_ios_alarm_sync_alarm_id', 'alarm_id'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE')
    )
    alarm_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('alarms.id', ondelete='CASCADE')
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


class GroupStudySchedule(Base):
    """Lịch hẹn học chung / báo thức nhóm đồng bộ 2 chiều Android ↔ Web iPhone (`T153`)."""

    __tablename__ = 'group_study_schedules'
    __table_args__ = (
        Index('ix_group_study_schedules_group_status', 'group_id', 'status', 'local_time'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    group_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('commitment_groups.id', ondelete='CASCADE')
    )
    creator_user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE')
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
    status: Mapped[str] = mapped_column(String(16), default='active')
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class GroupStudyScheduleMember(Base):
    """Phản hồi nhận kèo hẹn học và trạng thái hoàn thành trong ngày của từng thành viên (`T153`/`T155`)."""

    __tablename__ = 'group_study_schedule_members'
    __table_args__ = (
        UniqueConstraint('schedule_id', 'user_id', name='uq_group_schedule_member'),
        Index('ix_group_schedule_member_user_decision', 'user_id', 'decision'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    schedule_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('group_study_schedules.id', ondelete='CASCADE')
    )
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE')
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
        String(36), ForeignKey('users.id', ondelete='CASCADE')
    )
    subject_code: Mapped[str] = mapped_column(String(32), default='TOAN')
    topic_id: Mapped[str] = mapped_column(String(64), default='general')
    topic_label_vi: Mapped[str] = mapped_column(String(120), default='Ôn tập trọng tâm')
    planned_minutes: Mapped[int] = mapped_column(Integer, default=25)
    state: Mapped[str] = mapped_column(String(24), default='running')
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
        String(64), ForeignKey('commitment_groups.id', ondelete='CASCADE')
    )
    author_user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE')
    )
    rescuer_user_id: Mapped[str | None] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='SET NULL'), nullable=True
    )
    subject_code: Mapped[str] = mapped_column(String(32), default='TOAN')
    topic_label_vi: Mapped[str] = mapped_column(String(120), default='Câu hỏi cần gỡ rối')
    question_id: Mapped[str] = mapped_column(String(96))
    prompt_excerpt: Mapped[str] = mapped_column(Text)
    question_payload_json: Mapped[dict] = mapped_column(JSON, default=dict)
    rescuer_note_vi: Mapped[str] = mapped_column(Text, default='')
    reward_coins: Mapped[int] = mapped_column(Integer, default=15)
    status: Mapped[str] = mapped_column(String(16), default='open')
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    rescued_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )


class WebAuthHandoff(Base):
    """Mã chuyển phiên dùng 1 lần (15 phút) giữa Safari thường và biểu tượng Màn hình chính iPhone (`T153`)."""

    __tablename__ = 'web_auth_handoffs'
    __table_args__ = (
        UniqueConstraint('code_hash', name='uq_web_auth_handoff_code_hash'),
        UniqueConstraint('token_hash', name='uq_web_auth_handoff_token_hash'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    code_hash: Mapped[str] = mapped_column(String(64))
    token_hash: Mapped[str] = mapped_column(String(64))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    consumed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class WebPushSubscription(Base):
    """Lưu subscription Web Push (VAPID) cho trình duyệt iOS/Android/Desktop."""

    __tablename__ = 'web_push_subscriptions'
    __table_args__ = (
        UniqueConstraint('endpoint', name='uq_web_push_endpoint'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), index=True
    )
    endpoint: Mapped[str] = mapped_column(String(1024))
    p256dh: Mapped[str] = mapped_column(String(256))
    auth: Mapped[str] = mapped_column(String(128))
    user_agent: Mapped[str] = mapped_column(String(255), default='')
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class AiQuotaCounter(Base):
    """Bộ đếm lượt AI theo ngày/user và trạng thái tạm khóa khi hết quota (`T183`)."""

    __tablename__ = 'ai_quota_counters'
    __table_args__ = (
        UniqueConstraint('scope_key', name='uq_ai_quota_scope_key'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    scope_key: Mapped[str] = mapped_column(String(128))
    user_id: Mapped[str | None] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE'), nullable=True, index=True
    )
    used_count: Mapped[int] = mapped_column(Integer, default=0)
    daily_limit: Mapped[int] = mapped_column(Integer, default=80)
    last_exhausted_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    reset_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class AiWorkBackup(Base):
    """Sao lưu tự động bài đang làm & yêu cầu AI dở dang khi gần hết hoặc hết quota (`T183`)."""

    __tablename__ = 'ai_work_backups'
    __table_args__ = (
        UniqueConstraint('user_id', 'client_backup_id', name='uq_ai_work_backup_user_client'),
        Index('ix_ai_work_backups_user_status', 'user_id', 'status', 'updated_at'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE')
    )
    client_backup_id: Mapped[str] = mapped_column(String(128))
    task_type: Mapped[str] = mapped_column(String(32), default='exam_draft')
    subject_code: Mapped[str] = mapped_column(String(32), default='TOAN')
    title_vi: Mapped[str] = mapped_column(String(200), default='Bản lưu bài học')
    payload_json: Mapped[dict] = mapped_column(JSON, default=dict)
    result_json: Mapped[dict] = mapped_column(JSON, default=dict)
    status: Mapped[str] = mapped_column(String(24), default='saved')
    reason: Mapped[str] = mapped_column(String(24), default='near_limit')
    resume_after_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    error_message_vi: Mapped[str] = mapped_column(Text, default='')
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class ExamMatrix(Base):
    """Đề cương / Ma trận kiểm tra (Kho Cá nhân · Kho Nhóm · Mẫu cộng đồng) (`T185`)."""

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
    """Từng ô kiến thức trong Ma trận đề cương = 1 mảnh giáp Boss (`T185` / `T186`)."""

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


class StudySprint(Base):
    """Chặng học nhóm theo Ma trận đề cương đã xác nhận (`T189`)."""

    __tablename__ = 'study_sprints'
    __table_args__ = (
        Index('ix_study_sprints_group_status', 'group_id', 'status'),
        Index('ix_study_sprints_matrix', 'matrix_id', 'status'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    group_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('commitment_groups.id', ondelete='CASCADE')
    )
    matrix_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('exam_matrices.id', ondelete='CASCADE')
    )
    created_by_user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE')
    )
    track_key: Mapped[str] = mapped_column(String(96), default='L12:TOAN')
    subject_code: Mapped[str] = mapped_column(String(32), default='TOAN')
    title_vi: Mapped[str] = mapped_column(String(200), default='Chặng ôn thi nhóm')
    start_date: Mapped[str] = mapped_column(String(16))
    exam_date: Mapped[str] = mapped_column(String(16))
    alarm_time: Mapped[str] = mapped_column(String(8), default='19:30')
    time_zone: Mapped[str] = mapped_column(String(64), default='Asia/Ho_Chi_Minh')
    duration_minutes: Mapped[int] = mapped_column(Integer, default=45)
    reschedule_count_week: Mapped[int] = mapped_column(Integer, default=0)
    reschedule_week_key: Mapped[str] = mapped_column(String(16), default='')
    status: Mapped[str] = mapped_column(String(24), default='active')
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class StudySprintDay(Base):
    """Từng ngày trong Chặng học nhóm gắn 1 ô Ma trận (`T189`)."""

    __tablename__ = 'study_sprint_days'
    __table_args__ = (
        UniqueConstraint('sprint_id', 'day_index', name='uq_study_sprint_day'),
        Index('ix_study_sprint_days_sprint_date', 'sprint_id', 'local_date'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    sprint_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('study_sprints.id', ondelete='CASCADE')
    )
    day_index: Mapped[int] = mapped_column(Integer)
    local_date: Mapped[str] = mapped_column(String(16))
    phase: Mapped[str] = mapped_column(String(24), default='focus')
    cell_id: Mapped[str | None] = mapped_column(
        String(64), ForeignKey('exam_matrix_cells.id', ondelete='SET NULL'), nullable=True
    )
    topic_title_vi: Mapped[str] = mapped_column(String(220), default='Tổng hợp theo ma trận')
    subject_code: Mapped[str] = mapped_column(String(32), default='TOAN')
    alarm_time: Mapped[str] = mapped_column(String(8), default='19:30')
    rescheduled_from_time: Mapped[str | None] = mapped_column(String(8), nullable=True)
    status: Mapped[str] = mapped_column(String(24), default='scheduled')


class GroupAlarmEnrollment(Base):
    """Liên kết thành viên nhóm với lịch chuông Chặng học theo Ma trận (`T189`)."""

    __tablename__ = 'group_alarm_enrollments'
    __table_args__ = (
        UniqueConstraint('sprint_id', 'user_id', name='uq_group_alarm_enrollment'),
        Index('ix_group_alarm_enrollments_user_matrix', 'user_id', 'matrix_id', 'status'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    sprint_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('study_sprints.id', ondelete='CASCADE')
    )
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey('users.id', ondelete='CASCADE')
    )
    matrix_id: Mapped[str] = mapped_column(
        String(64), ForeignKey('exam_matrices.id', ondelete='CASCADE')
    )
    local_alarm_id: Mapped[str | None] = mapped_column(
        String(36), ForeignKey('alarms.id', ondelete='SET NULL'), nullable=True
    )
    alarm_time: Mapped[str] = mapped_column(String(8), default='19:30')
    time_zone: Mapped[str] = mapped_column(String(64), default='Asia/Ho_Chi_Minh')
    status: Mapped[str] = mapped_column(String(24), default='active')
    completed_days_json: Mapped[list[int]] = mapped_column(JSON, default=list)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class RankLedger(Base):
    """Nhật ký append-only biến động Elo/Rank (đồng bộ từ `match_ledger.jsonl` phía client)."""

    __tablename__ = 'rank_ledger'
    __table_args__ = (
        UniqueConstraint('user_id', 'idempotency_key', name='uq_rank_ledger_user_idem'),
        Index('ix_rank_ledger_user_track_subj', 'user_id', 'track', 'subject_code', 'created_at'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(String(36), ForeignKey('users.id', ondelete='CASCADE'))
    track: Mapped[str] = mapped_column(String(24), default='mastery')
    subject_code: Mapped[str] = mapped_column(String(32), default='TOAN')
    mode: Mapped[str] = mapped_column(String(48), default='quick_practice')
    item_id: Mapped[str] = mapped_column(String(120), default='')
    difficulty_tier: Mapped[int] = mapped_column(Integer, default=2)
    assisted: Mapped[bool] = mapped_column(Boolean, default=False)
    rapid_guess: Mapped[bool] = mapped_column(Boolean, default=False)
    correct: Mapped[bool] = mapped_column(Boolean, default=False)
    elapsed_ms: Mapped[int] = mapped_column(Integer, default=0)
    delta_elo: Mapped[int] = mapped_column(Integer, default=0)
    elo_after: Mapped[int] = mapped_column(Integer, default=1000)
    idempotency_key: Mapped[str] = mapped_column(String(128))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class PlayerRankProjection(Base):
    """Bảng chiếu nhanh Elo hiện tại theo từng track (`mastery` theo môn, `pvp` ở `GLOBAL`)."""

    __tablename__ = 'player_rank_projections'
    __table_args__ = (
        UniqueConstraint('user_id', 'track', 'subject_code', name='uq_player_rank_proj_key'),
        Index('ix_player_rank_proj_track_elo', 'track', 'subject_code', 'elo_rating'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(String(36), ForeignKey('users.id', ondelete='CASCADE'))
    track: Mapped[str] = mapped_column(String(24), default='mastery')
    subject_code: Mapped[str] = mapped_column(String(32), default='GLOBAL')
    elo_rating: Mapped[int] = mapped_column(Integer, default=1000)
    peak_elo: Mapped[int] = mapped_column(Integer, default=1000)
    attempts_count: Mapped[int] = mapped_column(Integer, default=0)
    wins: Mapped[int] = mapped_column(Integer, default=0)
    losses: Mapped[int] = mapped_column(Integer, default=0)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class DailyQuestInstance(Base):
    """Trạng thái nhiệm vụ kiếm Xu hằng ngày theo user & ngày local."""

    __tablename__ = 'daily_quest_instances'
    __table_args__ = (
        UniqueConstraint('user_id', 'local_date', 'quest_id', name='uq_daily_quest_instance'),
        Index('ix_daily_quest_user_date', 'user_id', 'local_date'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(String(36), ForeignKey('users.id', ondelete='CASCADE'))
    local_date: Mapped[str] = mapped_column(String(16))
    quest_id: Mapped[str] = mapped_column(String(48))
    progress: Mapped[int] = mapped_column(Integer, default=0)
    target: Mapped[int] = mapped_column(Integer, default=1)
    reward_coins: Mapped[int] = mapped_column(Integer, default=15)
    claimed: Mapped[bool] = mapped_column(Boolean, default=False)
    claimed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class Fsrs6CardState(Base):
    """Trạng thái trí nhớ FSRS-6 (Stability/Difficulty/Reps) theo từng thẻ câu hỏi."""

    __tablename__ = 'fsrs6_card_states'
    __table_args__ = (
        UniqueConstraint('user_id', 'card_id', name='uq_fsrs6_user_card'),
        Index('ix_fsrs6_user_subj_due', 'user_id', 'subject_code', 'due_at'),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_uuid)
    user_id: Mapped[str] = mapped_column(String(36), ForeignKey('users.id', ondelete='CASCADE'))
    card_id: Mapped[str] = mapped_column(String(128))
    subject_code: Mapped[str] = mapped_column(String(32), default='TOAN')
    stability: Mapped[float] = mapped_column(Float, default=1.0)
    difficulty: Mapped[float] = mapped_column(Float, default=5.0)
    reps: Mapped[int] = mapped_column(Integer, default=0)
    lapses: Mapped[int] = mapped_column(Integer, default=0)
    last_review_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    due_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )
