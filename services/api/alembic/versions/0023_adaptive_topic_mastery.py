"""Add adaptive_topic_mastery table for Shifted-Logistic Elo + FSRS-6 mastery tracking.

Revision ID: 0023_adaptive_topic_mastery
Revises: 0022_rank_ledger_quests_fsrs6
Create Date: 2027-01-02 22:45:00
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = '0023_adaptive_topic_mastery'
down_revision: Union[str, Sequence[str], None] = '0022_rank_ledger_quests_fsrs6'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if not inspector.has_table('adaptive_topic_mastery'):
        op.create_table(
            'adaptive_topic_mastery',
            sa.Column('id', sa.String(length=64), primary_key=True),
            sa.Column('user_id', sa.String(length=128), nullable=False),
            sa.Column('subject_code', sa.String(length=32), nullable=False),
            sa.Column('topic_code', sa.String(length=128), nullable=False),
            sa.Column('theta', sa.Float(), nullable=False, server_default='1000.0'),
            sa.Column('attempts', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('correct_count', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('avg_response_ms', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('total_hints', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('fsrs_stability', sa.Float(), nullable=False, server_default='1.0'),
            sa.Column('fsrs_difficulty', sa.Float(), nullable=False, server_default='5.0'),
            sa.Column('fsrs_reps', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('fsrs_lapses', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('desired_retention', sa.Float(), nullable=False, server_default='0.9'),
            sa.Column('next_review_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('sub_items_json', sa.Text(), nullable=False, server_default='[]'),
            sa.Column('last_outcome', sa.String(length=32), nullable=False, server_default='new'),
            sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.UniqueConstraint('user_id', 'subject_code', 'topic_code', name='uq_adaptive_user_subj_topic'),
        )
        op.create_index('ix_adaptive_topic_mastery_user_id', 'adaptive_topic_mastery', ['user_id'])
        op.create_index('ix_adaptive_topic_mastery_subject_code', 'adaptive_topic_mastery', ['subject_code'])
        op.create_index('ix_adaptive_topic_mastery_topic_code', 'adaptive_topic_mastery', ['topic_code'])


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if inspector.has_table('adaptive_topic_mastery'):
        op.drop_table('adaptive_topic_mastery')
