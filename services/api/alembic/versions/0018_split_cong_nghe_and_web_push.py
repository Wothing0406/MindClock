"""Split CONG_NGHE into CONG_NGHE_CN & CONG_NGHE_NN and add web_push_subscriptions (T180/T182).

Revision ID: 0018_split_cong_nghe_and_web_push
Revises: 0017_email_otp_auth
Create Date: 2026-12-18
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '0018_split_cong_nghe_and_web_push'
down_revision: Union[str, None] = '0017_email_otp_auth'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)

    if not inspector.has_table('web_push_subscriptions'):
        op.create_table(
            'web_push_subscriptions',
            sa.Column('id', sa.String(length=64), primary_key=True),
            sa.Column('user_id', sa.String(length=36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
            sa.Column('endpoint', sa.String(length=1024), nullable=False),
            sa.Column('p256dh', sa.String(length=256), nullable=False),
            sa.Column('auth', sa.String(length=128), nullable=False),
            sa.Column('user_agent', sa.String(length=255), nullable=False, server_default=''),
            sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
            sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False),
            sa.UniqueConstraint('endpoint', name='uq_web_push_endpoint'),
        )
        op.create_index('ix_web_push_subscriptions_user_id', 'web_push_subscriptions', ['user_id'])

    # Migrate legacy generic CONG_NGHE / technology rows safely to CONG_NGHE_CN / technology_ind
    for table_name in (
        'questions',
        'topic_progress',
        'subject_memories',
        'alarms',
        'timetable_slots',
        'study_rooms',
        'commitment_group_schedules',
        'group_mistake_bounties',
    ):
        if inspector.has_table(table_name):
            cols = {c['name'] for c in inspector.get_columns(table_name)}
            if 'subject_code' in cols:
                op.execute(sa.text(f"UPDATE {table_name} SET subject_code = 'CONG_NGHE_CN' WHERE UPPER(subject_code) IN ('CONG_NGHE', 'TECHNOLOGY')"))


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if inspector.has_table('web_push_subscriptions'):
        op.drop_table('web_push_subscriptions')
