"""Add shared App-Game wallet (Xu, Sao, Break Tickets, Streak Shields) and ledger (T130).

Revision ID: 0013_shared_wallet_break_tickets
Revises: 0012_profile_title_badge
Create Date: 2026-12-04
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '0013_shared_wallet_break_tickets'
down_revision: Union[str, None] = '0012_profile_title_badge'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if not inspector.has_table('user_wallets'):
        op.create_table(
            'user_wallets',
            sa.Column('user_id', sa.String(length=36), nullable=False),
            sa.Column('coins', sa.Integer(), nullable=False, server_default='30'),
            sa.Column('stars', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('break_tickets', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('streak_shields', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False),
            sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
            sa.PrimaryKeyConstraint('user_id'),
        )
    if not inspector.has_table('wallet_ledgers'):
        op.create_table(
            'wallet_ledgers',
            sa.Column('id', sa.String(length=64), nullable=False),
            sa.Column('user_id', sa.String(length=36), nullable=False),
            sa.Column('currency', sa.String(length=24), nullable=False),
            sa.Column('delta', sa.Integer(), nullable=False),
            sa.Column('reason', sa.String(length=160), nullable=False),
            sa.Column('source_type', sa.String(length=32), nullable=False, server_default='system'),
            sa.Column('source_id', sa.String(length=64), nullable=False, server_default=''),
            sa.Column('idempotency_key', sa.String(length=96), nullable=False),
            sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
            sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
            sa.PrimaryKeyConstraint('id'),
            sa.UniqueConstraint('user_id', 'idempotency_key', name='uq_wallet_ledger_idemp'),
        )
        op.create_index(
            'ix_wallet_ledgers_user_created',
            'wallet_ledgers',
            ['user_id', 'created_at'],
        )


def downgrade() -> None:
    op.drop_index('ix_wallet_ledgers_user_created', table_name='wallet_ledgers')
    op.drop_table('wallet_ledgers')
    op.drop_table('user_wallets')
