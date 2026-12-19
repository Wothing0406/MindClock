"""Add study_sprints, study_sprint_days, and group_alarm_enrollments tables (T189).

Revision ID: 0021_study_sprints_and_alarm_sync
Revises: 0020_exam_matrices_and_vault
Create Date: 2026-12-19 14:15:00
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = '0021_study_sprints_and_alarm_sync'
down_revision: Union[str, Sequence[str], None] = '0020_exam_matrices_and_vault'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)

    if not inspector.has_table('study_sprints'):
        op.create_table(
            'study_sprints',
            sa.Column('id', sa.String(length=64), primary_key=True),
            sa.Column('group_id', sa.String(length=64), sa.ForeignKey('commitment_groups.id', ondelete='CASCADE'), nullable=False),
            sa.Column('matrix_id', sa.String(length=64), sa.ForeignKey('exam_matrices.id', ondelete='CASCADE'), nullable=False),
            sa.Column('created_by_user_id', sa.String(length=36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
            sa.Column('track_key', sa.String(length=96), nullable=False, server_default='L12:TOAN'),
            sa.Column('subject_code', sa.String(length=32), nullable=False, server_default='TOAN'),
            sa.Column('title_vi', sa.String(length=200), nullable=False, server_default='Chặng ôn thi nhóm'),
            sa.Column('start_date', sa.String(length=16), nullable=False),
            sa.Column('exam_date', sa.String(length=16), nullable=False),
            sa.Column('alarm_time', sa.String(length=8), nullable=False, server_default='19:30'),
            sa.Column('time_zone', sa.String(length=64), nullable=False, server_default='Asia/Ho_Chi_Minh'),
            sa.Column('duration_minutes', sa.Integer(), nullable=False, server_default='45'),
            sa.Column('reschedule_count_week', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('reschedule_week_key', sa.String(length=16), nullable=False, server_default=''),
            sa.Column('status', sa.String(length=24), nullable=False, server_default='active'),
            sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        )
        op.create_index('ix_study_sprints_group_status', 'study_sprints', ['group_id', 'status'])
        op.create_index('ix_study_sprints_matrix', 'study_sprints', ['matrix_id', 'status'])

    if not inspector.has_table('study_sprint_days'):
        op.create_table(
            'study_sprint_days',
            sa.Column('id', sa.String(length=64), primary_key=True),
            sa.Column('sprint_id', sa.String(length=64), sa.ForeignKey('study_sprints.id', ondelete='CASCADE'), nullable=False),
            sa.Column('day_index', sa.Integer(), nullable=False),
            sa.Column('local_date', sa.String(length=16), nullable=False),
            sa.Column('phase', sa.String(length=24), nullable=False, server_default='focus'),
            sa.Column('cell_id', sa.String(length=64), sa.ForeignKey('exam_matrix_cells.id', ondelete='SET NULL'), nullable=True),
            sa.Column('topic_title_vi', sa.String(length=220), nullable=False, server_default='Tổng hợp theo ma trận'),
            sa.Column('subject_code', sa.String(length=32), nullable=False, server_default='TOAN'),
            sa.Column('alarm_time', sa.String(length=8), nullable=False, server_default='19:30'),
            sa.Column('rescheduled_from_time', sa.String(length=8), nullable=True),
            sa.Column('status', sa.String(length=24), nullable=False, server_default='scheduled'),
            sa.UniqueConstraint('sprint_id', 'day_index', name='uq_study_sprint_day'),
        )
        op.create_index('ix_study_sprint_days_sprint_date', 'study_sprint_days', ['sprint_id', 'local_date'])

    if not inspector.has_table('group_alarm_enrollments'):
        op.create_table(
            'group_alarm_enrollments',
            sa.Column('id', sa.String(length=64), primary_key=True),
            sa.Column('sprint_id', sa.String(length=64), sa.ForeignKey('study_sprints.id', ondelete='CASCADE'), nullable=False),
            sa.Column('user_id', sa.String(length=36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
            sa.Column('matrix_id', sa.String(length=64), sa.ForeignKey('exam_matrices.id', ondelete='CASCADE'), nullable=False),
            sa.Column('local_alarm_id', sa.String(length=36), sa.ForeignKey('alarms.id', ondelete='SET NULL'), nullable=True),
            sa.Column('alarm_time', sa.String(length=8), nullable=False, server_default='19:30'),
            sa.Column('time_zone', sa.String(length=64), nullable=False, server_default='Asia/Ho_Chi_Minh'),
            sa.Column('status', sa.String(length=24), nullable=False, server_default='active'),
            sa.Column('completed_days_json', sa.JSON(), nullable=False),
            sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.UniqueConstraint('sprint_id', 'user_id', name='uq_group_alarm_enrollment'),
        )
        op.create_index('ix_group_alarm_enrollments_user_matrix', 'group_alarm_enrollments', ['user_id', 'matrix_id', 'status'])


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if inspector.has_table('group_alarm_enrollments'):
        op.drop_table('group_alarm_enrollments')
    if inspector.has_table('study_sprint_days'):
        op.drop_table('study_sprint_days')
    if inspector.has_table('study_sprints'):
        op.drop_table('study_sprints')
