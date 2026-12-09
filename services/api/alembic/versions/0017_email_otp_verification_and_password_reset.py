"""Add email_verified_at on local_auth_accounts and email_otp_codes table (T164).

Revision ID: 0017_email_otp_auth
Revises: 0016_focus_pot_bounties
Create Date: 2026-12-09
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '0017_email_otp_auth'
down_revision: Union[str, None] = '0016_focus_pot_bounties'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def _has_column(inspector: sa.Inspector, table_name: str, column_name: str) -> bool:
    if not inspector.has_table(table_name):
        return False
    return any(col['name'] == column_name for col in inspector.get_columns(table_name))


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)

    if inspector.has_table('local_auth_accounts'):
        if not _has_column(inspector, 'local_auth_accounts', 'email_verified_at'):
            op.add_column(
                'local_auth_accounts',
                sa.Column('email_verified_at', sa.DateTime(timezone=True), nullable=True),
            )

    if not inspector.has_table('email_otp_codes'):
        op.create_table(
            'email_otp_codes',
            sa.Column('id', sa.String(length=64), nullable=False),
            sa.Column('email', sa.String(length=254), nullable=False),
            sa.Column('purpose', sa.String(length=32), nullable=False),
            sa.Column('code_hash', sa.String(length=128), nullable=False),
            sa.Column('attempts', sa.Integer(), nullable=False, server_default='0'),
            sa.Column('expires_at', sa.DateTime(timezone=True), nullable=False),
            sa.Column('consumed_at', sa.DateTime(timezone=True), nullable=True),
            sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
            sa.PrimaryKeyConstraint('id'),
        )
        op.create_index(
            'ix_email_otp_email_purpose_created',
            'email_otp_codes',
            ['email', 'purpose', 'created_at'],
        )


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if inspector.has_table('email_otp_codes'):
        op.drop_table('email_otp_codes')
    if _has_column(inspector, 'local_auth_accounts', 'email_verified_at'):
        op.drop_column('local_auth_accounts', 'email_verified_at')
