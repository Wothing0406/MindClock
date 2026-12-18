"""Add ai_quota_counters and ai_work_backups tables (T183).

Revision ID: 0019_ai_quota_and_backups
Revises: 0018_split_cong_nghe_and_web_push
Create Date: 2026-12-18 23:10:00
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = '0019_ai_quota_and_backups'
down_revision: Union[str, Sequence[str], None] = '0018_split_cong_nghe_and_web_push'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)

    if not inspector.has_table('ai_quota_counters'):
        op.create_table(
            'ai_quota_counters',
            sa.Column('id', sa.String(length=64), primary_key=True),
            sa.Column('scope_key', sa.String(length=128), nullable=False),
            sa.Column('user_id', sa.String(length=36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=True),
            sa.Column('used_count', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('daily_limit', sa.Integer(), nullable=False, server_default='80'),
            sa.Column('last_exhausted_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('reset_at', sa.DateTime(timezone=True), nullable=False),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.UniqueConstraint('scope_key', name='uq_ai_quota_scope_key'),
        )
        op.create_index('ix_ai_quota_counters_user_id', 'ai_quota_counters', ['user_id'])
        op.create_index('ix_ai_quota_counters_reset_at', 'ai_quota_counters', ['reset_at'])

    if not inspector.has_table('ai_work_backups'):
        op.create_table(
            'ai_work_backups',
            sa.Column('id', sa.String(length=64), primary_key=True),
            sa.Column('user_id', sa.String(length=36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
            sa.Column('client_backup_id', sa.String(length=128), nullable=False),
            sa.Column('task_type', sa.String(length=32), nullable=False, server_default='exam_draft'),
            sa.Column('subject_code', sa.String(length=32), nullable=False, server_default='TOAN'),
            sa.Column('title_vi', sa.String(length=200), nullable=False, server_default='Bản lưu bài học'),
            sa.Column('payload_json', sa.JSON(), nullable=False),
            sa.Column('result_json', sa.JSON(), nullable=False),
            sa.Column('status', sa.String(length=24), nullable=False, server_default='saved'),
            sa.Column('reason', sa.String(length=24), nullable=False, server_default='near_limit'),
            sa.Column('resume_after_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('error_message_vi', sa.Text(), nullable=False, server_default=''),
            sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.UniqueConstraint('user_id', 'client_backup_id', name='uq_ai_work_backup_user_client'),
        )
        op.create_index(
            'ix_ai_work_backups_user_status',
            'ai_work_backups',
            ['user_id', 'status', 'updated_at'],
        )


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if inspector.has_table('ai_work_backups'):
        op.drop_table('ai_work_backups')
    if inspector.has_table('ai_quota_counters'):
        op.drop_table('ai_quota_counters')
