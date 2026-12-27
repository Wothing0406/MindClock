"""Add rank_ledger, player_rank_projections, daily_quest_instances, and fsrs6_card_states tables.

Revision ID: 0022_rank_ledger_quests_fsrs6
Revises: 0021_study_sprints_and_alarm_sync
Create Date: 2026-12-27 19:45:00
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = '0022_rank_ledger_quests_fsrs6'
down_revision: Union[str, Sequence[str], None] = '0021_study_sprints_and_alarm_sync'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)

    if not inspector.has_table('rank_ledger'):
        op.create_table(
            'rank_ledger',
            sa.Column('id', sa.String(length=64), primary_key=True),
            sa.Column('user_id', sa.String(length=36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
            sa.Column('track', sa.String(length=24), nullable=False, server_default='mastery'),
            sa.Column('subject_code', sa.String(length=32), nullable=False, server_default='TOAN'),
            sa.Column('mode', sa.String(length=48), nullable=False, server_default='quick_practice'),
            sa.Column('item_id', sa.String(length=120), nullable=False, server_default=''),
            sa.Column('difficulty_tier', sa.Integer(), nullable=False, server_default='2'),
            sa.Column('assisted', sa.Boolean(), nullable=False, server_default=sa.false()),
            sa.Column('rapid_guess', sa.Boolean(), nullable=False, server_default=sa.false()),
            sa.Column('correct', sa.Boolean(), nullable=False, server_default=sa.false()),
            sa.Column('elapsed_ms', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('delta_elo', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('elo_after', sa.Integer(), nullable=False, server_default='1000'),
            sa.Column('idempotency_key', sa.String(length=128), nullable=False),
            sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.UniqueConstraint('user_id', 'idempotency_key', name='uq_rank_ledger_user_idem'),
        )
        op.create_index('ix_rank_ledger_user_track_subj', 'rank_ledger', ['user_id', 'track', 'subject_code', 'created_at'])

    if not inspector.has_table('player_rank_projections'):
        op.create_table(
            'player_rank_projections',
            sa.Column('id', sa.String(length=64), primary_key=True),
            sa.Column('user_id', sa.String(length=36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
            sa.Column('track', sa.String(length=24), nullable=False, server_default='mastery'),
            sa.Column('subject_code', sa.String(length=32), nullable=False, server_default='GLOBAL'),
            sa.Column('elo_rating', sa.Integer(), nullable=False, server_default='1000'),
            sa.Column('peak_elo', sa.Integer(), nullable=False, server_default='1000'),
            sa.Column('attempts_count', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('wins', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('losses', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.UniqueConstraint('user_id', 'track', 'subject_code', name='uq_player_rank_proj_key'),
        )
        op.create_index('ix_player_rank_proj_track_elo', 'player_rank_projections', ['track', 'subject_code', 'elo_rating'])

    if not inspector.has_table('daily_quest_instances'):
        op.create_table(
            'daily_quest_instances',
            sa.Column('id', sa.String(length=64), primary_key=True),
            sa.Column('user_id', sa.String(length=36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
            sa.Column('local_date', sa.String(length=16), nullable=False),
            sa.Column('quest_id', sa.String(length=48), nullable=False),
            sa.Column('progress', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('target', sa.Integer(), nullable=False, server_default='1'),
            sa.Column('reward_coins', sa.Integer(), nullable=False, server_default='15'),
            sa.Column('claimed', sa.Boolean(), nullable=False, server_default=sa.false()),
            sa.Column('claimed_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.UniqueConstraint('user_id', 'local_date', 'quest_id', name='uq_daily_quest_instance'),
        )
        op.create_index('ix_daily_quest_user_date', 'daily_quest_instances', ['user_id', 'local_date'])

    if not inspector.has_table('fsrs6_card_states'):
        op.create_table(
            'fsrs6_card_states',
            sa.Column('id', sa.String(length=64), primary_key=True),
            sa.Column('user_id', sa.String(length=36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
            sa.Column('card_id', sa.String(length=128), nullable=False),
            sa.Column('subject_code', sa.String(length=32), nullable=False, server_default='TOAN'),
            sa.Column('stability', sa.Float(), nullable=False, server_default='1.0'),
            sa.Column('difficulty', sa.Float(), nullable=False, server_default='5.0'),
            sa.Column('reps', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('lapses', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('last_review_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('due_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
            sa.UniqueConstraint('user_id', 'card_id', name='uq_fsrs6_user_card'),
        )
        op.create_index('ix_fsrs6_user_subj_due', 'fsrs6_card_states', ['user_id', 'subject_code', 'due_at'])


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    for tbl in ('fsrs6_card_states', 'daily_quest_instances', 'player_rank_projections', 'rank_ledger'):
        if inspector.has_table(tbl):
            op.drop_table(tbl)
