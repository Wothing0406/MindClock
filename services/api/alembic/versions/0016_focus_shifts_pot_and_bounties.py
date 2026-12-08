"""Add focus_shift_sessions, group pot stake columns, and group_mistake_bounties (T155).

Revision ID: 0016_focus_pot_bounties
Revises: 0015_ios_alarm_group_schedules
Create Date: 2026-12-08
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '0016_focus_pot_bounties'
down_revision: Union[str, None] = '0015_ios_alarm_group_schedules'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def _has_column(inspector: sa.Inspector, table_name: str, column_name: str) -> bool:
    if not inspector.has_table(table_name):
        return False
    return any(col['name'] == column_name for col in inspector.get_columns(table_name))


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)

    if not inspector.has_table('focus_shift_sessions'):
        op.create_table(
            'focus_shift_sessions',
            sa.Column('id', sa.String(length=64), nullable=False),
            sa.Column('user_id', sa.String(length=36), nullable=False),
            sa.Column('subject_code', sa.String(length=32), nullable=False, server_default='TOAN'),
            sa.Column('topic_id', sa.String(length=64), nullable=False, server_default='general'),
            sa.Column('topic_label_vi', sa.String(length=120), nullable=False, server_default='Ôn tập trọng tâm'),
            sa.Column('planned_minutes', sa.Integer(), nullable=False, server_default='25'),
            sa.Column('state', sa.String(length=24), nullable=False, server_default='running'),
            sa.Column('question_ids_json', sa.JSON(), nullable=False),
            sa.Column('checkout_started_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('checkout_deadline_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('correct_count', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('awarded_minutes', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('awarded_coins', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('started_at', sa.DateTime(timezone=True), nullable=False),
            sa.Column('completed_at', sa.DateTime(timezone=True), nullable=True),
            sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
            sa.PrimaryKeyConstraint('id'),
        )
        op.create_index(
            'ix_focus_shift_user_state',
            'focus_shift_sessions',
            ['user_id', 'state', 'started_at'],
        )

    if inspector.has_table('group_study_schedules'):
        if not _has_column(inspector, 'group_study_schedules', 'stake_coins'):
            op.add_column(
                'group_study_schedules',
                sa.Column('stake_coins', sa.Integer(), nullable=False, server_default='20'),
            )
        if not _has_column(inspector, 'group_study_schedules', 'pot_total_coins'):
            op.add_column(
                'group_study_schedules',
                sa.Column('pot_total_coins', sa.Integer(), nullable=False, server_default='0'),
            )

    if inspector.has_table('group_study_schedule_members'):
        if not _has_column(inspector, 'group_study_schedule_members', 'staked_coins'):
            op.add_column(
                'group_study_schedule_members',
                sa.Column('staked_coins', sa.Integer(), nullable=False, server_default='0'),
            )
        if not _has_column(inspector, 'group_study_schedule_members', 'reward_claimed_date'):
            op.add_column(
                'group_study_schedule_members',
                sa.Column('reward_claimed_date', sa.String(length=10), nullable=True),
            )

    if not inspector.has_table('group_mistake_bounties'):
        op.create_table(
            'group_mistake_bounties',
            sa.Column('id', sa.String(length=64), nullable=False),
            sa.Column('group_id', sa.String(length=64), nullable=False),
            sa.Column('author_user_id', sa.String(length=36), nullable=False),
            sa.Column('rescuer_user_id', sa.String(length=36), nullable=True),
            sa.Column('subject_code', sa.String(length=32), nullable=False, server_default='TOAN'),
            sa.Column('topic_label_vi', sa.String(length=120), nullable=False, server_default='Câu hỏi cần gỡ rối'),
            sa.Column('question_id', sa.String(length=96), nullable=False),
            sa.Column('prompt_excerpt', sa.Text(), nullable=False),
            sa.Column('question_payload_json', sa.JSON(), nullable=False),
            sa.Column('rescuer_note_vi', sa.Text(), nullable=False, server_default=''),
            sa.Column('reward_coins', sa.Integer(), nullable=False, server_default='15'),
            sa.Column('status', sa.String(length=16), nullable=False, server_default='open'),
            sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
            sa.Column('rescued_at', sa.DateTime(timezone=True), nullable=True),
            sa.ForeignKeyConstraint(['group_id'], ['commitment_groups.id'], ondelete='CASCADE'),
            sa.ForeignKeyConstraint(['author_user_id'], ['users.id'], ondelete='CASCADE'),
            sa.ForeignKeyConstraint(['rescuer_user_id'], ['users.id'], ondelete='SET NULL'),
            sa.PrimaryKeyConstraint('id'),
        )
        op.create_index(
            'ix_group_mistake_bounties_group_status',
            'group_mistake_bounties',
            ['group_id', 'status', 'created_at'],
        )


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if inspector.has_table('group_mistake_bounties'):
        op.drop_table('group_mistake_bounties')
    if inspector.has_table('focus_shift_sessions'):
        op.drop_table('focus_shift_sessions')
    if _has_column(inspector, 'group_study_schedule_members', 'reward_claimed_date'):
        op.drop_column('group_study_schedule_members', 'reward_claimed_date')
    if _has_column(inspector, 'group_study_schedule_members', 'staked_coins'):
        op.drop_column('group_study_schedule_members', 'staked_coins')
    if _has_column(inspector, 'group_study_schedules', 'pot_total_coins'):
        op.drop_column('group_study_schedules', 'pot_total_coins')
    if _has_column(inspector, 'group_study_schedules', 'stake_coins'):
        op.drop_column('group_study_schedules', 'stake_coins')
