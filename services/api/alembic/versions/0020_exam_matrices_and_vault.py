"""Add exam_matrices and exam_matrix_cells tables (T185).

Revision ID: 0020_exam_matrices_and_vault
Revises: 0019_ai_quota_and_backups
Create Date: 2026-12-19 14:05:00
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = '0020_exam_matrices_and_vault'
down_revision: Union[str, Sequence[str], None] = '0019_ai_quota_and_backups'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)

    if not inspector.has_table('exam_matrices'):
        op.create_table(
            'exam_matrices',
            sa.Column('id', sa.String(length=64), primary_key=True),
            sa.Column('owner_user_id', sa.String(length=36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
            sa.Column('group_id', sa.String(length=64), sa.ForeignKey('commitment_groups.id', ondelete='SET NULL'), nullable=True),
            sa.Column('parent_matrix_id', sa.String(length=64), nullable=True),
            sa.Column('scope', sa.String(length=24), nullable=False, server_default='personal'),
            sa.Column('track_key', sa.String(length=96), nullable=False, server_default='L12:TOAN'),
            sa.Column('subject_code', sa.String(length=32), nullable=False, server_default='TOAN'),
            sa.Column('grade_level', sa.String(length=24), nullable=False, server_default='Lớp 12'),
            sa.Column('title_vi', sa.String(length=200), nullable=False, server_default='Ma trận ôn tập'),
            sa.Column('exam_date', sa.String(length=16), nullable=True),
            sa.Column('source_kind', sa.String(length=24), nullable=False, server_default='text'),
            sa.Column('source_file_name', sa.String(length=160), nullable=False, server_default=''),
            sa.Column('source_text', sa.Text(), nullable=False, server_default=''),
            sa.Column('source_cleaned_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('alignment_score', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('status', sa.String(length=24), nullable=False, server_default='draft'),
            sa.Column('confirmed_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        )
        op.create_index('ix_exam_matrices_owner_scope', 'exam_matrices', ['owner_user_id', 'scope', 'status'])
        op.create_index('ix_exam_matrices_group_status', 'exam_matrices', ['group_id', 'status'])

    if not inspector.has_table('exam_matrix_cells'):
        op.create_table(
            'exam_matrix_cells',
            sa.Column('id', sa.String(length=64), primary_key=True),
            sa.Column('matrix_id', sa.String(length=64), sa.ForeignKey('exam_matrices.id', ondelete='CASCADE'), nullable=False),
            sa.Column('order_index', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('topic_id', sa.String(length=96), nullable=False, server_default='general'),
            sa.Column('topic_title_vi', sa.String(length=220), nullable=False),
            sa.Column('weight_points', sa.Float(), nullable=False, server_default='1.0'),
            sa.Column('question_quota', sa.Integer(), nullable=False, server_default='2'),
            sa.Column('difficulty_band', sa.String(length=16), nullable=False, server_default='medium'),
            sa.Column('verify_state', sa.String(length=24), nullable=False, server_default='needs_review'),
            sa.Column('user_confirmed', sa.Boolean(), nullable=False, server_default=sa.false()),
            sa.Column('armor_hp', sa.Integer(), nullable=False, server_default='30'),
            sa.Column('armor_remaining', sa.Integer(), nullable=False, server_default='30'),
            sa.Column('attempts_count', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('correct_count', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        )
        op.create_index('ix_exam_matrix_cells_matrix_order', 'exam_matrix_cells', ['matrix_id', 'order_index'])


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if inspector.has_table('exam_matrix_cells'):
        op.drop_table('exam_matrix_cells')
    if inspector.has_table('exam_matrices'):
        op.drop_table('exam_matrices')
