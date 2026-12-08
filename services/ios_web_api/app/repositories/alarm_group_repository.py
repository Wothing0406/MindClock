from __future__ import annotations

from datetime import datetime, timezone
import secrets
from sqlalchemy import func, select
from sqlalchemy.orm import Session, aliased

from app.db import (
    Alarm,
    AlarmSession,
    CommitmentGroup,
    CommitmentGroupInvite,
    CommitmentGroupMember,
    CommitmentPetCare,
    FocusShiftSession,
    GroupMistakeBounty,
    GroupStudySchedule,
    GroupStudyScheduleMember,
    IosAlarmSyncState,
    User,
    UserWallet,
    WalletLedger,
)
from app.envelope import AppError


class AlarmAndGroupRepository:
    """Truy vấn báo thức & nhóm học bằng batch JOIN / IN (triệt tiêu 100% N+1 Query)."""

    def __init__(self, db: Session) -> None:
        self.db = db

    # --- Alarms + iOS Shortcut Sync State ---

    def list_user_alarms_with_ios_state(
        self, user_id: str
    ) -> list[tuple[Alarm, IosAlarmSyncState | None]]:
        stmt = (
            select(Alarm, IosAlarmSyncState)
            .outerjoin(
                IosAlarmSyncState,
                (IosAlarmSyncState.alarm_id == Alarm.id)
                & (IosAlarmSyncState.user_id == user_id),
            )
            .where(Alarm.user_id == user_id)
            .order_by(Alarm.local_time.asc(), Alarm.created_at.asc())
        )
        return [(row[0], row[1]) for row in self.db.execute(stmt).all()]

    def get_alarm(self, alarm_id: str) -> Alarm | None:
        return self.db.get(Alarm, alarm_id)

    def upsert_ios_sync_state(
        self,
        *,
        user_id: str,
        alarm_id: str,
        shortcut_name: str,
        sync_status: str,
        payload_text: str = '',
    ) -> IosAlarmSyncState:
        now = datetime.now(timezone.utc)
        state = self.db.scalar(
            select(IosAlarmSyncState).where(
                IosAlarmSyncState.user_id == user_id,
                IosAlarmSyncState.alarm_id == alarm_id,
            )
        )
        if state is None:
            state = IosAlarmSyncState(
                user_id=user_id,
                alarm_id=alarm_id,
                shortcut_name=shortcut_name,
                sync_status=sync_status,
                last_shortcut_payload=payload_text,
                last_triggered_at=now if sync_status in {'pending_confirm', 'synced'} else None,
                confirmed_at=now if sync_status == 'synced' else None,
                updated_at=now,
            )
            self.db.add(state)
        else:
            state.shortcut_name = shortcut_name
            state.sync_status = sync_status
            if payload_text:
                state.last_shortcut_payload = payload_text
            if sync_status == 'pending_confirm':
                state.last_triggered_at = now
            elif sync_status == 'synced':
                state.confirmed_at = now
            state.updated_at = now
        self.db.flush()
        return state

    # --- Commitment Groups & Study Schedules (Zero N+1) ---

    def list_active_groups_for_user(self, user_id: str) -> list[CommitmentGroup]:
        stmt = (
            select(CommitmentGroup)
            .join(
                CommitmentGroupMember,
                (CommitmentGroupMember.group_id == CommitmentGroup.id)
                & (CommitmentGroupMember.user_id == user_id)
                & (CommitmentGroupMember.status == 'active'),
            )
            .where(CommitmentGroup.status == 'active')
            .order_by(CommitmentGroup.created_at.asc())
        )
        return list(self.db.scalars(stmt).all())

    def batch_load_group_members(
        self, group_ids: list[str]
    ) -> dict[str, list[tuple[CommitmentGroupMember, User]]]:
        if not group_ids:
            return {}
        stmt = (
            select(CommitmentGroupMember, User)
            .join(User, User.id == CommitmentGroupMember.user_id)
            .where(
                CommitmentGroupMember.group_id.in_(group_ids),
                CommitmentGroupMember.status == 'active',
            )
            .order_by(CommitmentGroupMember.joined_at.asc())
        )
        grouped: dict[str, list[tuple[CommitmentGroupMember, User]]] = {gid: [] for gid in group_ids}
        for member, user in self.db.execute(stmt).all():
            grouped.setdefault(member.group_id, []).append((member, user))
        return grouped

    def batch_load_awake_users_today(
        self, group_ids: list[str], member_user_ids: list[str], local_date: str
    ) -> set[str]:
        """Xác định thành viên đã hoàn thành thử thách báo thức hôm nay từ bảng chung với Android."""
        awake: set[str] = set()
        if group_ids:
            care_rows = self.db.scalars(
                select(CommitmentPetCare.user_id).where(
                    CommitmentPetCare.group_id.in_(group_ids),
                    CommitmentPetCare.local_date == local_date,
                )
            ).all()
            awake.update(care_rows)
        if member_user_ids:
            sess_rows = self.db.scalars(
                select(AlarmSession.user_id).where(
                    AlarmSession.user_id.in_(member_user_ids),
                    AlarmSession.local_date == local_date,
                    AlarmSession.state == 'completed',
                )
            ).all()
            awake.update(sess_rows)
        return awake

    def list_incoming_group_invites(
        self, user_id: str
    ) -> list[tuple[CommitmentGroupInvite, CommitmentGroup, User]]:
        now = datetime.now(timezone.utc)
        stmt = (
            select(CommitmentGroupInvite, CommitmentGroup, User)
            .join(CommitmentGroup, CommitmentGroup.id == CommitmentGroupInvite.group_id)
            .join(User, User.id == CommitmentGroupInvite.inviter_id)
            .where(
                CommitmentGroupInvite.recipient_id == user_id,
                CommitmentGroupInvite.status == 'pending',
                CommitmentGroup.status == 'active',
            )
            .order_by(CommitmentGroupInvite.created_at.desc())
        )
        valid: list[tuple[CommitmentGroupInvite, CommitmentGroup, User]] = []
        for inv, grp, inviter in self.db.execute(stmt).all():
            exp = inv.expires_at if inv.expires_at.tzinfo else inv.expires_at.replace(tzinfo=timezone.utc)
            if exp > now:
                valid.append((inv, grp, inviter))
        return valid

    def batch_load_group_schedules(
        self, group_ids: list[str]
    ) -> tuple[
        dict[str, list[tuple[GroupStudySchedule, User]]],
        dict[str, list[tuple[GroupStudyScheduleMember, User]]],
    ]:
        if not group_ids:
            return {}, {}
        sched_stmt = (
            select(GroupStudySchedule, User)
            .join(User, User.id == GroupStudySchedule.creator_user_id)
            .where(
                GroupStudySchedule.group_id.in_(group_ids),
                GroupStudySchedule.status == 'active',
            )
            .order_by(GroupStudySchedule.local_time.asc(), GroupStudySchedule.created_at.desc())
        )
        sched_rows = self.db.execute(sched_stmt).all()
        by_group: dict[str, list[tuple[GroupStudySchedule, User]]] = {gid: [] for gid in group_ids}
        schedule_ids: list[str] = []
        for sched, creator in sched_rows:
            by_group.setdefault(sched.group_id, []).append((sched, creator))
            schedule_ids.append(sched.id)

        members_by_sched: dict[str, list[tuple[GroupStudyScheduleMember, User]]] = {
            sid: [] for sid in schedule_ids
        }
        if schedule_ids:
            m_stmt = (
                select(GroupStudyScheduleMember, User)
                .join(User, User.id == GroupStudyScheduleMember.user_id)
                .where(GroupStudyScheduleMember.schedule_id.in_(schedule_ids))
                .order_by(GroupStudyScheduleMember.updated_at.asc())
            )
            for sm, usr in self.db.execute(m_stmt).all():
                members_by_sched.setdefault(sm.schedule_id, []).append((sm, usr))
        return by_group, members_by_sched

    def create_group(self, *, owner: User, name: str, pet_name: str) -> CommitmentGroup:
        alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
        code = ''.join(secrets.choice(alphabet) for _ in range(6))
        existing_count = len(self.list_active_groups_for_user(owner.id))
        grp = CommitmentGroup(
            owner_id=owner.id,
            group_code=code,
            name=name.strip(),
            time_zone=owner.time_zone or 'Asia/Ho_Chi_Minh',
            pet_name=pet_name.strip() or 'Mầm Sáng',
            max_members=4,
            status='active',
        )
        self.db.add(grp)
        self.db.flush()
        self.db.add(
            CommitmentGroupMember(
                group_id=grp.id,
                user_id=owner.id,
                role='owner',
                status='active',
                is_primary=(existing_count == 0),
            )
        )
        self.db.flush()
        return grp

    def join_group_by_code(self, *, user: User, group_code: str) -> CommitmentGroup | None:
        clean_code = group_code.strip().upper()
        grp = self.db.scalar(
            select(CommitmentGroup).where(
                CommitmentGroup.group_code == clean_code,
                CommitmentGroup.status == 'active',
            )
        )
        if grp is None:
            return None
        existing = self.db.scalar(
            select(CommitmentGroupMember).where(
                CommitmentGroupMember.group_id == grp.id,
                CommitmentGroupMember.user_id == user.id,
            )
        )
        active_members = self.db.scalars(
            select(CommitmentGroupMember).where(
                CommitmentGroupMember.group_id == grp.id,
                CommitmentGroupMember.status == 'active',
            )
        ).all()
        if existing is not None and existing.status == 'active':
            return grp
        if len(active_members) >= grp.max_members:
            raise ValueError('GROUP_FULL')
        has_any = len(self.list_active_groups_for_user(user.id)) > 0
        if existing is not None:
            existing.status = 'active'
            existing.left_at = None
            existing.is_primary = not has_any
        else:
            self.db.add(
                CommitmentGroupMember(
                    group_id=grp.id,
                    user_id=user.id,
                    role='member',
                    status='active',
                    is_primary=not has_any,
                )
            )
        self.db.flush()
        return grp

    def list_recent_wakeup_feed_cursor(
        self,
        group_ids: list[str],
        *,
        cursor: str | None = None,
        limit: int = 20,
    ) -> tuple[list[tuple[CommitmentPetCare, User, CommitmentGroup]], str | None]:
        """Cursor-based pagination cho bảng hoạt động dậy đúng giờ của nhóm."""
        if not group_ids:
            return [], None
        stmt = (
            select(CommitmentPetCare, User, CommitmentGroup)
            .join(User, User.id == CommitmentPetCare.user_id)
            .join(CommitmentGroup, CommitmentGroup.id == CommitmentPetCare.group_id)
            .where(CommitmentPetCare.group_id.in_(group_ids))
        )
        if cursor and '|' in cursor:
            ts_str, last_id = cursor.split('|', 1)
            try:
                cutoff = datetime.fromisoformat(ts_str)
                stmt = stmt.where(
                    (CommitmentPetCare.created_at < cutoff)
                    | ((CommitmentPetCare.created_at == cutoff) & (CommitmentPetCare.id < last_id))
                )
            except ValueError:
                pass
        stmt = stmt.order_by(
            CommitmentPetCare.created_at.desc(), CommitmentPetCare.id.desc()
        ).limit(limit + 1)
        rows = list(self.db.execute(stmt).all())
        next_cursor: str | None = None
        if len(rows) > limit:
            rows = rows[:limit]
            tail_care = rows[-1][0]
            next_cursor = f'{tail_care.created_at.isoformat()}|{tail_care.id}'
        return [(r[0], r[1], r[2]) for r in rows], next_cursor

    def get_wallet_coins(self, user_id: str) -> int:
        w = self.db.get(UserWallet, user_id)
        return w.coins if w is not None else 30

    def adjust_wallet_coins_atomic(
        self,
        *,
        user_id: str,
        delta: int,
        reason: str,
        source_type: str,
        source_id: str,
        idempotency_key: str,
    ) -> int:
        wallet = self.db.get(UserWallet, user_id)
        if wallet is None:
            wallet = UserWallet(user_id=user_id, coins=30)
            self.db.add(wallet)
            self.db.flush()

        existing = self.db.scalar(
            select(WalletLedger).where(
                WalletLedger.user_id == user_id,
                WalletLedger.idempotency_key == idempotency_key,
            )
        )
        if existing is not None:
            return wallet.coins

        if delta < 0 and wallet.coins + delta < 0:
            raise AppError(
                422,
                'INSUFFICIENT_COINS',
                f'Cần {-delta} Xu để góp Hũ Kèo (bạn đang có {wallet.coins} Xu). Vào hoàn thành 1 ca học để nhận thêm Xu nhé!',
            )
        wallet.coins += delta
        self.db.add(
            WalletLedger(
                user_id=user_id,
                currency='coins',
                delta=delta,
                reason=reason[:160],
                source_type=source_type[:32],
                source_id=source_id[:64],
                idempotency_key=idempotency_key[:96],
            )
        )
        self.db.flush()
        return wallet.coins

    def batch_load_group_bounties(
        self, group_ids: list[str]
    ) -> dict[str, list[tuple[GroupMistakeBounty, User, User | None]]]:
        if not group_ids:
            return {}
        RescuerUser = aliased(User)
        stmt = (
            select(GroupMistakeBounty, User, RescuerUser)
            .join(User, User.id == GroupMistakeBounty.author_user_id)
            .outerjoin(RescuerUser, RescuerUser.id == GroupMistakeBounty.rescuer_user_id)
            .where(GroupMistakeBounty.group_id.in_(group_ids))
            .order_by(
                GroupMistakeBounty.status.asc(),
                GroupMistakeBounty.created_at.desc(),
            )
        )
        by_group: dict[str, list[tuple[GroupMistakeBounty, User, User | None]]] = {
            gid: [] for gid in group_ids
        }
        for bounty, author, rescuer in self.db.execute(stmt).all():
            bucket = by_group.setdefault(bounty.group_id, [])
            if len(bucket) < 12:
                bucket.append((bounty, author, rescuer))
        return by_group

    def get_today_focus_minutes(self, user_id: str, day_start_utc: datetime) -> int:
        total = self.db.scalar(
            select(func.coalesce(func.sum(FocusShiftSession.awarded_minutes), 0)).where(
                FocusShiftSession.user_id == user_id,
                FocusShiftSession.state == 'completed',
                FocusShiftSession.completed_at >= day_start_utc,
            )
        )
        return int(total or 0)

    def get_active_focus_shift(self, user_id: str) -> FocusShiftSession | None:
        return self.db.scalar(
            select(FocusShiftSession)
            .where(
                FocusShiftSession.user_id == user_id,
                FocusShiftSession.state.in_(['running', 'checkout_pending']),
            )
            .order_by(FocusShiftSession.started_at.desc())
        )
