"""Add equipped custom title and badge IDs to user_community_profiles (T112).

Revision ID: 0012_profile_title_badge
Revises: 0011_room_lifecycle_invites
Create Date: 2026-12-04
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '0012_profile_title_badge'
down_revision: Union[str, None] = '0011_room_lifecycle_invites'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        'user_community_profiles',
        sa.Column('equipped_title_id', sa.String(length=48), nullable=True),
    )
    op.add_column(
        'user_community_profiles',
        sa.Column(
            'equipped_badge_id',
            sa.String(length=48),
            nullable=False,
            server_default='tan_binh',
        ),
    )


def downgrade() -> None:
    op.drop_column('user_community_profiles', 'equipped_badge_id')
    op.drop_column('user_community_profiles', 'equipped_title_id')
