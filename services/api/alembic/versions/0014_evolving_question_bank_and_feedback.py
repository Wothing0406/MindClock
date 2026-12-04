"""Add evolving_firestore_docs table for VNHSGE reference templates, curriculum pacing, exam blueprints, and quality feedback loop (T136).

Revision ID: 0014_evolving_question_bank
Revises: 0013_shared_wallet_break_tickets
Create Date: 2026-12-05
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '0014_evolving_question_bank'
down_revision: Union[str, None] = '0013_shared_wallet_break_tickets'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if not inspector.has_table('evolving_firestore_docs'):
        op.create_table(
            'evolving_firestore_docs',
            sa.Column('id', sa.String(length=96), nullable=False),
            sa.Column('collection_name', sa.String(length=48), nullable=False),
            sa.Column('doc_id', sa.String(length=96), nullable=False),
            sa.Column('subject', sa.String(length=32), nullable=False, server_default=''),
            sa.Column('grade', sa.String(length=16), nullable=False, server_default=''),
            sa.Column('topic', sa.String(length=96), nullable=False, server_default=''),
            sa.Column('status', sa.String(length=32), nullable=False, server_default='ACTIVE'),
            sa.Column('exam_year', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('attempt_count', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('correct_count', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('payload_json', sa.JSON(), nullable=False),
            sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False),
            sa.PrimaryKeyConstraint('id'),
            sa.UniqueConstraint('collection_name', 'doc_id', name='uq_evolving_fs_col_doc'),
        )
        op.create_index(
            'ix_evolving_fs_lookup',
            'evolving_firestore_docs',
            ['collection_name', 'subject', 'grade', 'topic', 'status'],
        )
        op.create_index(
            'ix_evolving_fs_quality_sweep',
            'evolving_firestore_docs',
            ['collection_name', 'status', 'attempt_count'],
        )


def downgrade() -> None:
    op.drop_index('ix_evolving_fs_quality_sweep', table_name='evolving_firestore_docs')
    op.drop_index('ix_evolving_fs_lookup', table_name='evolving_firestore_docs')
    op.drop_table('evolving_firestore_docs')
