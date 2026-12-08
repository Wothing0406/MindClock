"""Add iOS alarm Shortcut sync state, group study schedules, and Safari-to-PWA handoff tables (T153).

Revision ID: 0015_ios_alarm_group_schedules
Revises: 0014_evolving_question_bank
Create Date: 2026-12-08
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '0015_ios_alarm_group_schedules'
down_revision: Union[str, None] = '0014_evolving_question_bank'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)

    if not inspector.has_table('ios_alarm_sync_states'):
        op.create_table(
            'ios_alarm_sync_states',
            sa.Column('id', sa.String(length=64), nullable=False),
            sa.Column('user_id', sa.String(length=36), nullable=False),
            sa.Column('alarm_id', sa.String(length=36), nullable=False),
            sa.Column('shortcut_name', sa.String(length=80), nullable=False, server_default='MindClock_Alarm'),
            sa.Column('sync_status', sa.String(length=24), nullable=False, server_default='not_installed'),
            sa.Column('last_shortcut_payload', sa.String(length=255), nullable=False, server_default=''),
            sa.Column('last_triggered_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('confirmed_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False),
            sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
            sa.ForeignKeyConstraint(['alarm_id'], ['alarms.id'], ondelete='CASCADE'),
            sa.PrimaryKeyConstraint('id'),
            sa.UniqueConstraint('user_id', 'alarm_id', name='uq_ios_alarm_sync_user_alarm'),
        )
        op.create_index(
            'ix_ios_alarm_sync_user_status',
            'ios_alarm_sync_states',
            ['user_id', 'sync_status'],
        )
        op.create_index(
            'ix_ios_alarm_sync_alarm_id',
            'ios_alarm_sync_states',
            ['alarm_id'],
        )

    if not inspector.has_table('group_study_schedules'):
        op.create_table(
            'group_study_schedules',
            sa.Column('id', sa.String(length=64), nullable=False),
            sa.Column('group_id', sa.String(length=64), nullable=False),
            sa.Column('creator_user_id', sa.String(length=36), nullable=False),
            sa.Column('local_time', sa.String(length=8), nullable=False),
            sa.Column('time_zone', sa.String(length=64), nullable=False, server_default='Asia/Ho_Chi_Minh'),
            sa.Column('weekdays_json', sa.JSON(), nullable=False),
            sa.Column('subject_code', sa.String(length=32), nullable=False, server_default='TOAN'),
            sa.Column('label', sa.String(length=120), nullable=False, server_default='Hẹn học nhóm'),
            sa.Column('status', sa.String(length=16), nullable=False, server_default='active'),
            sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False),
            sa.ForeignKeyConstraint(['group_id'], ['commitment_groups.id'], ondelete='CASCADE'),
            sa.ForeignKeyConstraint(['creator_user_id'], ['users.id'], ondelete='CASCADE'),
            sa.PrimaryKeyConstraint('id'),
        )
        op.create_index(
            'ix_group_study_schedules_group_status',
            'group_study_schedules',
            ['group_id', 'status', 'local_time'],
        )

    if not inspector.has_table('group_study_schedule_members'):
        op.create_table(
            'group_study_schedule_members',
            sa.Column('id', sa.String(length=64), nullable=False),
            sa.Column('schedule_id', sa.String(length=64), nullable=False),
            sa.Column('user_id', sa.String(length=36), nullable=False),
            sa.Column('decision', sa.String(length=16), nullable=False, server_default='pending'),
            sa.Column('linked_alarm_id', sa.String(length=36), nullable=True),
            sa.Column('ios_sync_status', sa.String(length=24), nullable=False, server_default='not_installed'),
            sa.Column('last_completed_date', sa.String(length=10), nullable=True),
            sa.Column('responded_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False),
            sa.ForeignKeyConstraint(['schedule_id'], ['group_study_schedules.id'], ondelete='CASCADE'),
            sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
            sa.ForeignKeyConstraint(['linked_alarm_id'], ['alarms.id'], ondelete='SET NULL'),
            sa.PrimaryKeyConstraint('id'),
            sa.UniqueConstraint('schedule_id', 'user_id', name='uq_group_schedule_member'),
        )
        op.create_index(
            'ix_group_schedule_member_user_decision',
            'group_study_schedule_members',
            ['user_id', 'decision'],
        )

    if not inspector.has_table('web_auth_handoffs'):
        op.create_table(
            'web_auth_handoffs',
            sa.Column('id', sa.String(length=64), nullable=False),
            sa.Column('user_id', sa.String(length=36), nullable=False),
            sa.Column('code_hash', sa.String(length=64), nullable=False),
            sa.Column('token_hash', sa.String(length=64), nullable=False),
            sa.Column('expires_at', sa.DateTime(timezone=True), nullable=False),
            sa.Column('consumed_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
            sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
            sa.PrimaryKeyConstraint('id'),
            sa.UniqueConstraint('code_hash', name='uq_web_auth_handoff_code_hash'),
            sa.UniqueConstraint('token_hash', name='uq_web_auth_handoff_token_hash'),
        )
        op.create_index('ix_web_auth_handoffs_expires_at', 'web_auth_handoffs', ['expires_at'])
        op.create_index('ix_web_auth_handoffs_user_id', 'web_auth_handoffs', ['user_id'])


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    for tbl in (
        'web_auth_handoffs',
        'group_study_schedule_members',
        'group_study_schedules',
        'ios_alarm_sync_states',
    ):
        if inspector.has_table(tbl):
            op.drop_table(tbl)
