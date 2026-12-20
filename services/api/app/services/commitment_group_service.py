from __future__ import annotations

from datetime import date, datetime, timedelta, timezone
import secrets
from typing import Any
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session, aliased

from app.db.models import (
    CommitmentGroup,
    CommitmentGroupBusyDay,
    CommitmentGroupInvite,
    CommitmentGroupJoinRequest,
    CommitmentGroupMember,
    CommitmentPetCare,
    Friendship,
    GroupMistakeBounty,
    GroupStudySchedule,
    GroupStudyScheduleMember,
    User,
    UserCommunityProfile,
    UserWallet,
    WalletLedger,
)


class CommitmentGroupError(Exception):
    def __init__(self, status_code: int, code: str, message_vi: str):
        super().__init__(message_vi)
        self.status_code = status_code
        self.code = code
        self.message_vi = message_vi


class CommitmentGroupService:
    MAX_MEMBERS = 4
    MAX_ACTIVE_GROUPS = 3
    INVITE_HOURS = 72
    MONTHLY_BUSY_QUOTA = 2

    def __init__(self, db: Session):
        self.db = db

    def create_group(self, user: User, *, name: str, pet_name: str) -> dict[str, Any]:
        existing_memberships = self._active_memberships(user.id)
        self._require_group_capacity(user.id)
        clean_name = ' '.join(name.split())
        clean_pet = ' '.join(pet_name.split())
        if len(clean_name) < 2 or not clean_pet:
            raise CommitmentGroupError(422, 'INVALID_GROUP_INPUT', 'Tên nhóm hoặc tên pet chưa hợp lệ.')
        group = CommitmentGroup(
            owner_id=user.id,
            group_code=self._new_code(),
            name=clean_name,
            time_zone=user.time_zone or 'Asia/Ho_Chi_Minh',
            pet_name=clean_pet,
            max_members=self.MAX_MEMBERS,
        )
        self.db.add(group)
        self.db.flush()
        self.db.add(CommitmentGroupMember(
            group_id=group.id,
            user_id=user.id,
            role='owner',
            is_primary=not existing_memberships,
        ))
        self.db.commit()
        return self.detail(user.id, group.id)

    def hub(self, user_id: str) -> dict[str, Any]:
        now = datetime.now(timezone.utc)
        invites = list(self.db.scalars(select(CommitmentGroupInvite).where(
            CommitmentGroupInvite.recipient_id == user_id,
            CommitmentGroupInvite.status == 'pending',
        ).order_by(CommitmentGroupInvite.created_at.desc())))
        incoming = []
        for invite in invites:
            if self._aware(invite.expires_at) <= now:
                invite.status = 'expired'
                continue
            group = self.db.get(CommitmentGroup, invite.group_id)
            inviter = self.db.get(User, invite.inviter_id)
            if group and group.status == 'active':
                incoming.append(self._invite_wire(invite, group, inviter))
        memberships = self._active_memberships(user_id)
        self.db.commit()
        return {
            'group': self.detail(user_id, memberships[0].group_id) if memberships else None,
            'groups': [self.detail(user_id, item.group_id) for item in memberships],
            'incomingInvites': incoming,
            'membershipLimit': self.MAX_ACTIVE_GROUPS,
        }

    def detail(self, user_id: str, group_id: str) -> dict[str, Any]:
        group = self._group(group_id)
        viewer = self._active_member(group_id, user_id)
        if viewer is None:
            raise CommitmentGroupError(403, 'GROUP_MEMBER_REQUIRED', 'Bạn không còn ở trong nhóm này.')
        memberships = list(self.db.scalars(select(CommitmentGroupMember).where(
            CommitmentGroupMember.group_id == group_id,
            CommitmentGroupMember.status == 'active',
        ).order_by(CommitmentGroupMember.joined_at.asc())))
        requests = list(self.db.scalars(select(CommitmentGroupJoinRequest).where(
            CommitmentGroupJoinRequest.group_id == group_id,
            CommitmentGroupJoinRequest.status == 'pending',
        ).order_by(CommitmentGroupJoinRequest.created_at.asc()))) if viewer.role == 'owner' else []

        needed_uids = {m.user_id for m in memberships} | {r.user_id for r in requests}
        users_map = {
            u.id: u for u in self.db.scalars(select(User).where(User.id.in_(needed_uids))).all()
        } if needed_uids else {}
        profiles_map = {
            p.user_id: p
            for p in self.db.scalars(
                select(UserCommunityProfile).where(UserCommunityProfile.user_id.in_(needed_uids))
            ).all()
        } if needed_uids else {}

        members = []
        for item in memberships:
            u_row = users_map.get(item.user_id)
            p_row = profiles_map.get(item.user_id)
            members.append({
                'userId': item.user_id,
                'alias': u_row.alias if u_row else 'Học sinh MindClock',
                'avatarId': p_row.avatar_id if p_row else 'avatar_sunrise',
                'role': item.role,
                'isSelf': item.user_id == user_id,
            })
        pending_requests = []
        for request in requests:
            candidate = users_map.get(request.user_id)
            p_row = profiles_map.get(request.user_id)
            pending_requests.append({
                'requestId': request.id,
                'userId': request.user_id,
                'alias': candidate.alias if candidate else 'Học sinh MindClock',
                'avatarId': p_row.avatar_id if p_row else 'avatar_sunrise',
            })
        return {
            'groupId': group.id,
            'groupCode': group.group_code,
            'name': group.name,
            'ownerId': group.owner_id,
            'isOwner': viewer.role == 'owner',
            'isPrimary': viewer.is_primary,
            'maxMembers': group.max_members,
            'members': members,
            'pendingRequests': pending_requests,
            'pet': self._pet_summary(group, viewer_user_id=viewer.user_id),
            'schedules': self._schedules_wire(group.id, viewer_id=user_id),
            'bounties': self._bounties_wire(group.id, viewer_id=user_id),
        }

    def invite(self, owner_id: str, group_id: str, recipient_id: str) -> dict[str, Any]:
        group = self._require_owner(owner_id, group_id)
        if recipient_id == owner_id or not self._are_friends(owner_id, recipient_id):
            raise CommitmentGroupError(403, 'FRIEND_REQUIRED', 'Chỉ có thể mời một người đã kết bạn hai chiều.')
        if self._active_member(group_id, recipient_id):
            raise CommitmentGroupError(409, 'ALREADY_IN_GROUP', 'Bạn này đã ở trong nhóm.')
        self._require_group_capacity(recipient_id)
        now = datetime.now(timezone.utc)
        existing = self.db.scalar(select(CommitmentGroupInvite).where(
            CommitmentGroupInvite.group_id == group_id,
            CommitmentGroupInvite.recipient_id == recipient_id,
            CommitmentGroupInvite.status == 'pending',
        ))
        if existing and self._aware(existing.expires_at) > now:
            raise CommitmentGroupError(409, 'INVITE_ALREADY_PENDING', 'Lời mời đang chờ phản hồi.')
        invite = CommitmentGroupInvite(
            group_id=group.id,
            inviter_id=owner_id,
            recipient_id=recipient_id,
            expires_at=now + timedelta(hours=self.INVITE_HOURS),
        )
        self.db.add(invite)
        self.db.commit()
        return {'inviteId': invite.id, 'status': invite.status, 'expiresAt': invite.expires_at.isoformat()}

    def respond_invite(self, user_id: str, invite_id: str, decision: str) -> dict[str, Any]:
        invite = self.db.get(CommitmentGroupInvite, invite_id)
        if invite is None or invite.recipient_id != user_id:
            raise CommitmentGroupError(404, 'INVITE_NOT_FOUND', 'Không tìm thấy lời mời.')
        now = datetime.now(timezone.utc)
        if invite.status != 'pending':
            raise CommitmentGroupError(409, 'INVITE_ALREADY_RESOLVED', 'Lời mời đã được xử lý.')
        if self._aware(invite.expires_at) <= now:
            invite.status = 'expired'
            self.db.commit()
            raise CommitmentGroupError(409, 'INVITE_EXPIRED', 'Lời mời đã hết hạn.')
        if decision == 'decline':
            invite.status = 'declined'
            invite.responded_at = now
            self.db.commit()
            return {'status': 'declined'}
        self._join_locked(user_id, invite.group_id)
        invite.status = 'accepted'
        invite.responded_at = now
        self.db.commit()
        return self.detail(user_id, invite.group_id)

    def request_join(self, user_id: str, group_code: str) -> dict[str, Any]:
        self._require_group_capacity(user_id)
        group = self.db.scalar(select(CommitmentGroup).where(
            CommitmentGroup.group_code == group_code.strip().upper(),
            CommitmentGroup.status == 'active',
        ))
        if group is None:
            raise CommitmentGroupError(404, 'GROUP_NOT_FOUND', 'Mã nhóm không tồn tại.')
        request = self.db.scalar(select(CommitmentGroupJoinRequest).where(
            CommitmentGroupJoinRequest.group_id == group.id,
            CommitmentGroupJoinRequest.user_id == user_id,
        ))
        if request and request.status == 'pending':
            raise CommitmentGroupError(409, 'JOIN_REQUEST_PENDING', 'Yêu cầu đang chờ trưởng nhóm duyệt.')
        if request:
            request.status = 'pending'
            request.responded_at = None
            request.created_at = datetime.now(timezone.utc)
        else:
            request = CommitmentGroupJoinRequest(group_id=group.id, user_id=user_id)
            self.db.add(request)
        self.db.commit()
        return {'requestId': request.id, 'status': request.status, 'groupName': group.name}

    def respond_join_request(self, owner_id: str, group_id: str, request_id: str, decision: str) -> dict[str, Any]:
        self._require_owner(owner_id, group_id)
        request = self.db.get(CommitmentGroupJoinRequest, request_id)
        if request is None or request.group_id != group_id or request.status != 'pending':
            raise CommitmentGroupError(404, 'JOIN_REQUEST_NOT_FOUND', 'Yêu cầu không còn hiệu lực.')
        request.responded_at = datetime.now(timezone.utc)
        if decision in ('decline', 'reject'):
            request.status = 'rejected'
        else:
            self._join_locked(request.user_id, group_id)
            request.status = 'accepted'
        self.db.commit()
        return self.detail(owner_id, group_id)

    def remove_member(self, owner_id: str, group_id: str, member_user_id: str) -> dict[str, Any]:
        self._require_owner(owner_id, group_id)
        member = self._active_member(group_id, member_user_id)
        if member is None or member.role == 'owner':
            raise CommitmentGroupError(409, 'MEMBER_NOT_REMOVABLE', 'Không thể xóa thành viên này.')
        member.status = 'removed'
        member.left_at = datetime.now(timezone.utc)
        member.is_primary = False
        self._ensure_primary(member_user_id)
        self.db.commit()
        return self.detail(owner_id, group_id)

    def leave(self, user_id: str, group_id: str) -> dict[str, Any]:
        member = self._active_member(group_id, user_id)
        if member is None:
            raise CommitmentGroupError(404, 'MEMBERSHIP_NOT_FOUND', 'Bạn không ở trong nhóm này.')
        if member.role == 'owner':
            raise CommitmentGroupError(409, 'OWNER_MUST_DELETE_GROUP', 'Trưởng nhóm cần xóa nhóm thay vì rời nhóm.')
        member.status = 'left'
        member.left_at = datetime.now(timezone.utc)
        member.is_primary = False
        self._ensure_primary(user_id)
        self.db.commit()
        return {'status': 'left'}

    def delete_group(self, owner_id: str, group_id: str) -> None:
        group = self._require_owner(owner_id, group_id)
        affected_users = [item.user_id for item in self._active_group_members(group_id)]
        self.db.delete(group)
        self.db.flush()
        for user_id in affected_users:
            self._ensure_primary(user_id)
        self.db.commit()

    def set_primary(self, user_id: str, group_id: str) -> dict[str, Any]:
        self.db.execute(select(User.id).where(User.id == user_id).with_for_update()).scalar_one()
        target = self._active_member(group_id, user_id)
        if target is None:
            raise CommitmentGroupError(403, 'GROUP_MEMBER_REQUIRED', 'Bạn không còn ở trong nhóm này.')
        memberships = self._active_memberships(user_id)
        for item in memberships:
            item.is_primary = False
        # Flush the demotion first. PostgreSQL checks the partial unique index
        # while each UPDATE batch is applied, so swapping True/False in one
        # executemany can momentarily look like two primary pets.
        self.db.flush()
        target.is_primary = True
        self.db.commit()
        return self.hub(user_id)

    def record_activity_care(
        self,
        user_id: str,
        source_id: str,
        *,
        source_type: str,
        care_kind: str,
        xp_delta: int,
        at: datetime | None = None,
    ) -> list[dict[str, Any]]:
        memberships = self._active_memberships(user_id)
        if not memberships:
            return []
        event_at = at or datetime.now(timezone.utc)
        results: list[dict[str, Any]] = []
        for member in memberships:
            group = self._group(member.group_id)
            try:
                local_date = event_at.astimezone(ZoneInfo(group.time_zone)).date().isoformat()
            except ZoneInfoNotFoundError:
                local_date = event_at.astimezone(ZoneInfo('Asia/Ho_Chi_Minh')).date().isoformat()
            existing = self.db.scalar(select(CommitmentPetCare).where(or_(
                (CommitmentPetCare.group_id == group.id) &
                (CommitmentPetCare.source_type == source_type) &
                (CommitmentPetCare.source_id == source_id),
                (CommitmentPetCare.group_id == group.id) &
                (CommitmentPetCare.user_id == user_id) &
                (CommitmentPetCare.local_date == local_date) &
                (CommitmentPetCare.care_kind == care_kind),
            )))
            if existing is None:
                self.db.add(CommitmentPetCare(
                    group_id=group.id, user_id=user_id, local_date=local_date,
                    source_type=source_type, source_id=source_id,
                    care_kind=care_kind, xp_delta=xp_delta,
                ))
                self.db.flush()
            results.append({'groupId': group.id, 'recorded': existing is None, 'localDate': local_date})
        return results

    def record_study_care(self, user_id: str, source_id: str, *, at: datetime | None = None) -> list[dict[str, Any]]:
        return self.record_activity_care(
            user_id, source_id, source_type='study_session', care_kind='study_care',
            xp_delta=10, at=at,
        )

    def record_morning_challenge(self, user_id: str, source_id: str, *, at: datetime | None = None) -> list[dict[str, Any]]:
        return self.record_activity_care(
            user_id, source_id, source_type='alarm_session',
            care_kind='morning_challenge', xp_delta=20, at=at,
        )

    def record_daily_report(self, user_id: str, source_id: str, *, at: datetime | None = None) -> list[dict[str, Any]]:
        return self.record_activity_care(
            user_id, source_id, source_type='daily_report',
            care_kind='daily_report', xp_delta=10, at=at,
        )

    def report_busy_today(
        self,
        user_id: str,
        group_id: str,
        *,
        reason: str = 'exam',
        local_date: str | None = None,
    ) -> dict[str, Any]:
        group = self._group(group_id)
        viewer = self._active_member(group_id, user_id)
        if viewer is None:
            raise CommitmentGroupError(403, 'FORBIDDEN_MEMBER', 'Bạn không phải thành viên nhóm này.')
        try:
            today = datetime.now(timezone.utc).astimezone(ZoneInfo(group.time_zone)).date()
        except ZoneInfoNotFoundError:
            today = datetime.now(timezone.utc).astimezone(ZoneInfo('Asia/Ho_Chi_Minh')).date()

        target_date = today.isoformat()
        if local_date and local_date.strip():
            try:
                target_date = date.fromisoformat(local_date.strip()).isoformat()
            except ValueError:
                pass
        month_key = target_date[:7]

        existing = self.db.scalar(
            select(CommitmentGroupBusyDay).where(
                CommitmentGroupBusyDay.group_id == group_id,
                CommitmentGroupBusyDay.user_id == user_id,
                CommitmentGroupBusyDay.local_date == target_date,
            )
        )
        if existing is None:
            used_this_month = self.db.scalar(
                select(func.count()).select_from(CommitmentGroupBusyDay).where(
                    CommitmentGroupBusyDay.group_id == group_id,
                    CommitmentGroupBusyDay.user_id == user_id,
                    CommitmentGroupBusyDay.month_key == month_key,
                )
            ) or 0
            if used_this_month >= self.MONTHLY_BUSY_QUOTA:
                raise CommitmentGroupError(
                    409,
                    'BUSY_QUOTA_EXCEEDED',
                    f'Bạn đã dùng hết {self.MONTHLY_BUSY_QUOTA}/{self.MONTHLY_BUSY_QUOTA} lượt xin bận trong tháng {month_key}.',
                )
            self.db.add(
                CommitmentGroupBusyDay(
                    group_id=group_id,
                    user_id=user_id,
                    local_date=target_date,
                    month_key=month_key,
                    reason=(reason.strip() or 'exam')[:64],
                )
            )
            self.db.flush()
        return self.detail(user_id, group_id)

    def _pet_summary(
        self,
        group: CommitmentGroup,
        *,
        viewer_user_id: str | None = None,
    ) -> dict[str, Any]:
        active_member_ids = {m.user_id for m in self._active_group_members(group.id)}
        rows = self.db.execute(
            select(CommitmentPetCare.local_date, CommitmentPetCare.user_id).where(
                CommitmentPetCare.group_id == group.id,
                CommitmentPetCare.care_kind.in_(('study_care', 'morning_challenge', 'daily_report')),
            )
        ).all()
        users_by_date: dict[str, set[str]] = {}
        for local_date, care_user_id in rows:
            users_by_date.setdefault(local_date, set()).add(care_user_id)

        busy_rows = self.db.execute(
            select(CommitmentGroupBusyDay.local_date, CommitmentGroupBusyDay.user_id).where(
                CommitmentGroupBusyDay.group_id == group.id,
            )
        ).all()
        busy_by_date: dict[str, set[str]] = {}
        for b_date, b_uid in busy_rows:
            busy_by_date.setdefault(b_date, set()).add(b_uid)

        # Ngày đủ 100% thành viên hoàn thành -> cộng +1 Chuỗi.
        completed_days_set = {
            local_date
            for local_date, uids in users_by_date.items()
            if active_member_ids and active_member_ids.issubset(uids)
        }
        # Ngày có bạn xin bận hợp lệ & mọi thành viên không bận còn lại đều hoàn thành -> bảo lưu nguyên Chuỗi N.
        preserved_days_set: set[str] = set()
        for b_date, b_uids in busy_by_date.items():
            if b_date in completed_days_set or not active_member_ids:
                continue
            active_busy = active_member_ids & b_uids
            non_busy = active_member_ids - active_busy
            if active_busy and non_busy and non_busy.issubset(users_by_date.get(b_date, set())):
                preserved_days_set.add(b_date)

        days = sorted(completed_days_set)
        try:
            today = datetime.now(timezone.utc).astimezone(ZoneInfo(group.time_zone)).date()
        except ZoneInfoNotFoundError:
            today = datetime.now(timezone.utc).astimezone(ZoneInfo('Asia/Ho_Chi_Minh')).date()
        today_iso = today.isoformat()
        month_key = today_iso[:7]
        member_count = len(active_member_ids)
        today_count = len(active_member_ids & users_by_date.get(today_iso, set()))
        busy_today_uids = active_member_ids & busy_by_date.get(today_iso, set())
        busy_count_today = len(busy_today_uids)
        all_done_today = member_count > 0 and today_count >= member_count
        streak_preserved_today = (
            today_iso in preserved_days_set
            or (busy_count_today > 0 and today_count + busy_count_today >= member_count)
        )
        streak = self._streak(days, today, preserved_days=preserved_days_set)
        best_streak = max(streak, self._best_streak(days, preserved_days=preserved_days_set))
        total = len(days)
        total_xp = self.db.scalar(select(func.coalesce(func.sum(CommitmentPetCare.xp_delta), 0)).where(
            CommitmentPetCare.group_id == group.id,
        )) or 0
        stage = 4 if total_xp >= 320 else 3 if total_xp >= 160 else 2 if total_xp >= 60 else 1
        milestone_label = (
            'Chuỗi 100+'
            if streak >= 100
            else (f'Chuỗi {streak}' if streak > 0 else 'Chưa mở chuỗi')
        )
        my_busy_used = 0
        busy_today_by_me = False
        if viewer_user_id:
            busy_today_by_me = viewer_user_id in busy_today_uids
            my_busy_used = int(
                self.db.scalar(
                    select(func.count()).select_from(CommitmentGroupBusyDay).where(
                        CommitmentGroupBusyDay.group_id == group.id,
                        CommitmentGroupBusyDay.user_id == viewer_user_id,
                        CommitmentGroupBusyDay.month_key == month_key,
                    )
                )
                or 0
            )
        return {
            'key': group.pet_key,
            'name': group.pet_name,
            'stage': stage,
            'stageLabelVi': ('Mầm non', 'Mầm khỏe', 'Mầm vươn', 'Mầm bền bỉ')[stage - 1],
            'totalCareDays': total,
            'currentStreakDays': streak,
            'bestStreakDays': best_streak,
            'todayCareCount': int(today_count),
            'memberCount': member_count,
            'allMembersDoneToday': all_done_today,
            'targetRatio': 0.6,
            'requiredMembersToday': max(1, (member_count * 6 + 9) // 10) if member_count > 0 else 1,
            'groupTargetMetToday': member_count > 0 and today_count >= ((member_count * 6 + 9) // 10),
            'lateNightCutoffVi': '23h30',
            'streakMilestoneLabelVi': milestone_label,
            'busyCountToday': busy_count_today,
            'streakPreservedToday': streak_preserved_today,
            'shieldsAvailable': min(2, best_streak // 7),
            'myBusyQuotaUsed': my_busy_used,
            'myBusyQuotaLimit': self.MONTHLY_BUSY_QUOTA,
            'busyTodayByMe': busy_today_by_me,
            'totalXp': int(total_xp),
            'nextStageXp': (60, 160, 320, 320)[stage - 1],
            'progressionVersion': group.progression_version,
        }

    @staticmethod
    def _best_streak(days: list[str], *, preserved_days: set[str] | None = None) -> int:
        parsed = {date.fromisoformat(value) for value in days}
        if preserved_days:
            parsed |= {date.fromisoformat(value) for value in preserved_days}
        best = 0
        for day in parsed:
            if (day - timedelta(days=1)) not in parsed:
                run = 1
                cursor = day + timedelta(days=1)
                while cursor in parsed:
                    run += 1
                    cursor += timedelta(days=1)
                if run > best:
                    best = run
        return best

    @staticmethod
    def _streak(
        days: list[str],
        today: date,
        *,
        preserved_days: set[str] | None = None,
    ) -> int:
        parsed = {date.fromisoformat(value) for value in days}
        preserved = {date.fromisoformat(value) for value in (preserved_days or set())}
        cursor = today if (today in parsed or today in preserved) else today - timedelta(days=1)
        count = 0
        while cursor in parsed or cursor in preserved:
            if cursor in parsed:
                count += 1
            cursor -= timedelta(days=1)
        return count

    def _new_code(self) -> str:
        for _ in range(8):
            code = secrets.token_hex(3).upper()
            if self.db.scalar(select(CommitmentGroup.id).where(CommitmentGroup.group_code == code)) is None:
                return code
        raise CommitmentGroupError(503, 'GROUP_CODE_UNAVAILABLE', 'Chưa thể cấp mã nhóm. Hãy thử lại.')

    def _group(self, group_id: str) -> CommitmentGroup:
        group = self.db.get(CommitmentGroup, group_id)
        if group is None or group.status != 'active':
            raise CommitmentGroupError(404, 'GROUP_NOT_FOUND', 'Không tìm thấy nhóm cam kết.')
        return group

    def _require_owner(self, user_id: str, group_id: str) -> CommitmentGroup:
        group = self._group(group_id)
        if group.owner_id != user_id:
            raise CommitmentGroupError(403, 'GROUP_OWNER_REQUIRED', 'Chỉ trưởng nhóm được thực hiện thao tác này.')
        return group

    def _active_member(self, group_id: str, user_id: str) -> CommitmentGroupMember | None:
        return self.db.scalar(select(CommitmentGroupMember).where(
            CommitmentGroupMember.group_id == group_id,
            CommitmentGroupMember.user_id == user_id,
            CommitmentGroupMember.status == 'active',
        ))

    def _active_memberships(self, user_id: str) -> list[CommitmentGroupMember]:
        return list(self.db.scalars(select(CommitmentGroupMember).join(
            CommitmentGroup, CommitmentGroup.id == CommitmentGroupMember.group_id
        ).where(
            CommitmentGroupMember.user_id == user_id,
            CommitmentGroupMember.status == 'active',
            CommitmentGroup.status == 'active',
        ).order_by(CommitmentGroupMember.is_primary.desc(), CommitmentGroupMember.joined_at.asc())))

    def _active_group_members(self, group_id: str) -> list[CommitmentGroupMember]:
        return list(self.db.scalars(select(CommitmentGroupMember).where(
            CommitmentGroupMember.group_id == group_id,
            CommitmentGroupMember.status == 'active',
        )))

    def _ensure_primary(self, user_id: str) -> None:
        memberships = self._active_memberships(user_id)
        if memberships and not any(item.is_primary for item in memberships):
            memberships[0].is_primary = True

    def _require_group_capacity(self, user_id: str) -> None:
        # Locking the user serializes competing accepts/approvals on PostgreSQL.
        self.db.execute(select(User.id).where(User.id == user_id).with_for_update()).scalar_one()
        if len(self._active_memberships(user_id)) >= self.MAX_ACTIVE_GROUPS:
            raise CommitmentGroupError(409, 'ACTIVE_GROUP_LIMIT', 'Bạn đã tham gia đủ 3 nhóm cam kết đang hoạt động.')

    def _join_locked(self, user_id: str, group_id: str) -> None:
        self._require_group_capacity(user_id)
        group = self.db.execute(select(CommitmentGroup).where(
            CommitmentGroup.id == group_id,
            CommitmentGroup.status == 'active',
        ).with_for_update()).scalar_one_or_none()
        if group is None:
            raise CommitmentGroupError(404, 'GROUP_NOT_FOUND', 'Không tìm thấy nhóm cam kết.')
        count = self.db.scalar(select(func.count()).select_from(CommitmentGroupMember).where(
            CommitmentGroupMember.group_id == group_id,
            CommitmentGroupMember.status == 'active',
        )) or 0
        if count >= group.max_members:
            raise CommitmentGroupError(409, 'GROUP_FULL', 'Nhóm đã đủ thành viên.')
        old = self.db.scalar(select(CommitmentGroupMember).where(
            CommitmentGroupMember.group_id == group_id,
            CommitmentGroupMember.user_id == user_id,
        ))
        has_active_membership = bool(self._active_memberships(user_id))
        if old:
            old.status = 'active'
            old.role = 'member'
            old.left_at = None
            old.joined_at = datetime.now(timezone.utc)
            old.is_primary = not has_active_membership
        else:
            self.db.add(CommitmentGroupMember(
                group_id=group_id,
                user_id=user_id,
                is_primary=not has_active_membership,
            ))
        self.db.flush()

    def _are_friends(self, a: str, b: str) -> bool:
        low, high = sorted((a, b))
        return self.db.scalar(select(Friendship.id).where(
            Friendship.user_a_id == low,
            Friendship.user_b_id == high,
        )) is not None

    @staticmethod
    def _invite_wire(invite: CommitmentGroupInvite, group: CommitmentGroup, inviter: User | None) -> dict[str, Any]:
        return {
            'inviteId': invite.id,
            'groupId': group.id,
            'groupName': group.name,
            'inviterAlias': inviter.alias if inviter else 'Học sinh MindClock',
            'expiresAt': invite.expires_at.isoformat(),
        }

    @staticmethod
    def _aware(value: datetime) -> datetime:
        return value if value.tzinfo else value.replace(tzinfo=timezone.utc)

    def _adjust_coins(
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
        exists = self.db.scalar(select(WalletLedger).where(
            WalletLedger.user_id == user_id,
            WalletLedger.idempotency_key == idempotency_key,
        ))
        if exists is not None:
            return wallet.coins
        if delta < 0 and wallet.coins + delta < 0:
            raise CommitmentGroupError(
                422,
                'INSUFFICIENT_COINS',
                f'Cần {-delta} Xu để góp Hũ Kèo (hiện có {wallet.coins} Xu).',
            )
        wallet.coins += delta
        self.db.add(WalletLedger(
            user_id=user_id,
            currency='coins',
            delta=delta,
            reason=reason[:160],
            source_type=source_type[:32],
            source_id=source_id[:64],
            idempotency_key=idempotency_key[:96],
        ))
        self.db.flush()
        return wallet.coins

    def _schedules_wire(self, group_id: str, *, viewer_id: str) -> list[dict[str, Any]]:
        sched_rows = self.db.execute(
            select(GroupStudySchedule, User)
            .join(User, User.id == GroupStudySchedule.creator_user_id)
            .where(
                GroupStudySchedule.group_id == group_id,
                GroupStudySchedule.status == 'active',
            )
            .order_by(GroupStudySchedule.local_time.asc(), GroupStudySchedule.created_at.desc())
        ).all()
        if not sched_rows:
            return []
        sids = [s.id for s, _ in sched_rows]
        sm_rows = self.db.execute(
            select(GroupStudyScheduleMember, User)
            .join(User, User.id == GroupStudyScheduleMember.user_id)
            .where(GroupStudyScheduleMember.schedule_id.in_(sids))
            .order_by(GroupStudyScheduleMember.updated_at.asc())
        ).all()
        sm_by_sched: dict[str, list[tuple[GroupStudyScheduleMember, User]]] = {sid: [] for sid in sids}
        for sm, u_row in sm_rows:
            sm_by_sched.setdefault(sm.schedule_id, []).append((sm, u_row))

        out: list[dict[str, Any]] = []
        for sched, creator in sched_rows:
            my_decision = 'pending'
            my_staked = 0
            staked_count = 0
            for sm, u_row in sm_by_sched.get(sched.id, []):
                if sm.staked_coins > 0:
                    staked_count += 1
                if u_row.id == viewer_id:
                    my_decision = sm.decision
                    my_staked = sm.staked_coins
            out.append({
                'scheduleId': sched.id,
                'groupId': group_id,
                'creatorUserId': creator.id,
                'creatorAlias': creator.alias,
                'localTime': sched.local_time,
                'weekdays': list(sched.weekdays_json or [1, 2, 3, 4, 5, 6, 7]),
                'subjectCode': sched.subject_code,
                'label': sched.label,
                'stakeCoins': sched.stake_coins,
                'potTotalCoins': sched.pot_total_coins,
                'stakedMemberCount': staked_count,
                'myStakedCoins': my_staked,
                'myDecision': my_decision,
            })
        return out

    def _bounties_wire(self, group_id: str, *, viewer_id: str) -> list[dict[str, Any]]:
        Rescuer = aliased(User)
        rows = self.db.execute(
            select(GroupMistakeBounty, User, Rescuer)
            .join(User, User.id == GroupMistakeBounty.author_user_id)
            .outerjoin(Rescuer, Rescuer.id == GroupMistakeBounty.rescuer_user_id)
            .where(GroupMistakeBounty.group_id == group_id)
            .order_by(GroupMistakeBounty.status.asc(), GroupMistakeBounty.created_at.desc())
            .limit(12)
        ).all()
        out: list[dict[str, Any]] = []
        for b, author, rescuer in rows:
            q_raw = b.question_payload_json or {}
            q_fmt = str(
                q_raw.get('questionFormat')
                or ('multiple_choice' if q_raw.get('options') else 'short_answer')
            )
            pub_q: dict[str, Any] | None = None
            if b.status == 'open':
                pub_q = {
                    'questionId': str(q_raw.get('questionId') or b.question_id),
                    'subjectCode': b.subject_code,
                    'subjectLabelVi': str(q_raw.get('subjectLabelVi') or b.subject_code),
                    'gradeBand': str(q_raw.get('gradeBand') or 'Lớp 12'),
                    'topicTitleVi': b.topic_label_vi,
                    'questionFormat': q_fmt,
                    'formatLabelVi': (
                        'Đúng / Sai 4 ý'
                        if q_fmt == 'true_false'
                        else ('Điền đáp số ngắn' if q_fmt == 'short_answer' else 'Chọn 1 đáp án')
                    ),
                    'prompt': str(q_raw.get('prompt') or b.prompt_excerpt),
                }
                if q_fmt == 'multiple_choice':
                    pub_q['options'] = list(q_raw.get('options') or [])
                elif q_fmt == 'true_false':
                    pub_q['statements'] = [
                        {'key': str(s.get('key') or ''), 'textVi': str(s.get('textVi') or '')}
                        for s in (q_raw.get('statements') or [])
                    ]
                else:
                    pub_q['unitHintVi'] = str(q_raw.get('unitHintVi') or 'Điền đáp số ngắn gọn')
            out.append({
                'bountyId': b.id,
                'groupId': b.group_id,
                'authorUserId': author.id,
                'authorAlias': author.alias,
                'isMine': author.id == viewer_id,
                'subjectCode': b.subject_code,
                'topicLabelVi': b.topic_label_vi,
                'questionId': b.question_id,
                'promptExcerpt': b.prompt_excerpt,
                'options': list(q_raw.get('options') or []),
                'questionFormat': q_fmt,
                'question': pub_q,
                'rewardCoins': b.reward_coins,
                'status': b.status,
                'rescuerAlias': rescuer.alias if rescuer else None,
                'rescuerNoteVi': b.rescuer_note_vi or None,
                'createdAt': b.created_at.isoformat(),
            })
        return out

    def create_schedule(
        self,
        user: User,
        group_id: str,
        *,
        local_time: str,
        weekdays: list[int],
        subject_code: str,
        label: str,
        stake_coins: int = 20,
    ) -> dict[str, Any]:
        group = self._group(group_id)
        if self._active_member(group_id, user.id) is None:
            raise CommitmentGroupError(403, 'GROUP_MEMBER_REQUIRED', 'Bạn không ở trong nhóm này.')
        clean_days = sorted({int(d) for d in weekdays if 1 <= int(d) <= 7}) or [1, 2, 3, 4, 5, 6, 7]
        sched = GroupStudySchedule(
            group_id=group_id,
            creator_user_id=user.id,
            local_time=local_time,
            time_zone=user.time_zone or 'Asia/Ho_Chi_Minh',
            weekdays_json=clean_days,
            subject_code=subject_code.strip().upper() or 'TOAN',
            label=label.strip() or f'Học cùng {group.name}',
            stake_coins=stake_coins,
            pot_total_coins=0,
            status='active',
        )
        self.db.add(sched)
        self.db.flush()
        if stake_coins > 0:
            self._adjust_coins(
                user_id=user.id,
                delta=-stake_coins,
                reason=f'Góp Hũ Kèo hẹn học nhóm {group.name}',
                source_type='group_schedule_pot',
                source_id=sched.id,
                idempotency_key=f'pact_stake:{sched.id}:{user.id}',
            )
            sched.pot_total_coins += stake_coins
        now = datetime.now(timezone.utc)
        for m in self._active_group_members(group_id):
            is_creator = m.user_id == user.id
            self.db.add(GroupStudyScheduleMember(
                schedule_id=sched.id,
                user_id=m.user_id,
                decision='accepted' if is_creator else 'pending',
                staked_coins=stake_coins if is_creator else 0,
                responded_at=now if is_creator else None,
            ))
        self.db.commit()
        return self.detail(user.id, group_id)

    def accept_schedule(self, user: User, schedule_id: str) -> dict[str, Any]:
        sched = self.db.get(GroupStudySchedule, schedule_id)
        if sched is None or sched.status != 'active':
            raise CommitmentGroupError(404, 'SCHEDULE_NOT_FOUND', 'Lịch hẹn không còn hiệu lực.')
        sm = self.db.scalar(select(GroupStudyScheduleMember).where(
            GroupStudyScheduleMember.schedule_id == schedule_id,
            GroupStudyScheduleMember.user_id == user.id,
        ))
        if sm is None:
            raise CommitmentGroupError(403, 'GROUP_MEMBER_REQUIRED', 'Bạn không ở trong nhóm của kèo này.')
        if sched.stake_coins > 0 and sm.staked_coins == 0:
            self._adjust_coins(
                user_id=user.id,
                delta=-sched.stake_coins,
                reason='Góp Hũ Kèo hẹn học nhóm',
                source_type='group_schedule_pot',
                source_id=sched.id,
                idempotency_key=f'pact_stake:{sched.id}:{user.id}',
            )
            sm.staked_coins = sched.stake_coins
            sched.pot_total_coins += sched.stake_coins
        sm.decision = 'accepted'
        sm.responded_at = datetime.now(timezone.utc)
        self.db.commit()
        return self.detail(user.id, sched.group_id)

    def create_bounty(
        self,
        user: User,
        group_id: str,
        *,
        subject_code: str,
        topic_label_vi: str,
        question_id: str,
        prompt_excerpt: str,
        options: list[str],
        correct_index: int | None,
        short_answer_canonical: str | None,
    ) -> dict[str, Any]:
        if self._active_member(group_id, user.id) is None:
            raise CommitmentGroupError(403, 'GROUP_MEMBER_REQUIRED', 'Bạn không ở trong nhóm này.')
        q_fmt = 'multiple_choice' if len(options) >= 2 else 'short_answer'
        payload = {
            'questionId': question_id,
            'subjectCode': subject_code.strip().upper() or 'TOAN',
            'topicTitleVi': topic_label_vi.strip() or 'Câu hỏi cần gỡ rối',
            'questionFormat': q_fmt,
            'prompt': prompt_excerpt.strip(),
            'options': list(options),
            'correctIndex': int(correct_index or 0),
            'shortAnswerCanonical': (short_answer_canonical or '').strip(),
            'acceptedAnswers': [(short_answer_canonical or '').strip()] if short_answer_canonical else [],
        }
        bounty = GroupMistakeBounty(
            group_id=group_id,
            author_user_id=user.id,
            subject_code=payload['subjectCode'],
            topic_label_vi=payload['topicTitleVi'],
            question_id=question_id,
            prompt_excerpt=prompt_excerpt.strip()[:400],
            question_payload_json=payload,
            reward_coins=15,
            status='open',
        )
        self.db.add(bounty)
        self.db.commit()
        return self.detail(user.id, group_id)

    def rescue_bounty(
        self,
        user: User,
        group_id: str,
        bounty_id: str,
        *,
        chosen_option_index: int | None,
        true_false_choices: list[bool] | None = None,
        short_answer_text: str | None,
        explanation_vi: str,
    ) -> dict[str, Any]:
        if self._active_member(group_id, user.id) is None:
            raise CommitmentGroupError(403, 'GROUP_MEMBER_REQUIRED', 'Bạn không ở trong nhóm này.')
        bounty = self.db.scalar(
            select(GroupMistakeBounty)
            .where(GroupMistakeBounty.id == bounty_id)
            .with_for_update()
        )
        if bounty is None or bounty.group_id != group_id:
            raise CommitmentGroupError(404, 'BOUNTY_NOT_FOUND', 'Không tìm thấy câu cần cứu bồ.')
        if bounty.author_user_id == user.id:
            raise CommitmentGroupError(422, 'SELF_RESCUE_FORBIDDEN', 'Bạn không thể tự cứu câu do chính mình đăng.')
        if bounty.status != 'open':
            raise CommitmentGroupError(409, 'BOUNTY_ALREADY_RESCUED', 'Câu này đã được bạn khác giải cứu rồi.')
        q = bounty.question_payload_json or {}
        fmt = str(q.get('questionFormat') or 'multiple_choice')
        if fmt == 'multiple_choice':
            if chosen_option_index is None or int(chosen_option_index) != int(q.get('correctIndex') or 0):
                raise CommitmentGroupError(422, 'WRONG_RESCUE_ANSWER', 'Đáp án chưa khớp, bạn kiểm tra lại trước khi gửi cứu bồ nhé.')
        elif fmt == 'true_false':
            stmts = q.get('statements') or []
            if not true_false_choices or len(true_false_choices) != len(stmts):
                raise CommitmentGroupError(422, 'WRONG_RESCUE_ANSWER', 'Bạn hãy chọn đủ Đúng hoặc Sai cho các mệnh đề.')
            for idx, st in enumerate(stmts):
                if bool(true_false_choices[idx]) != bool(st.get('isTrue')):
                    raise CommitmentGroupError(422, 'WRONG_RESCUE_ANSWER', 'Còn mệnh đề chưa khớp, bạn kiểm tra lại trước khi cứu bồ nhé.')
        else:
            raw_ans = (short_answer_text or '').strip().lower().replace(',', '.')
            expected = str(q.get('shortAnswerCanonical') or '').strip().lower().replace(',', '.')
            if not raw_ans or not expected or raw_ans != expected:
                raise CommitmentGroupError(422, 'WRONG_RESCUE_ANSWER', 'Đáp số chưa khớp, bạn kiểm tra lại phép tính nhé.')
        bounty.status = 'rescued'
        bounty.rescuer_user_id = user.id
        bounty.rescuer_note_vi = explanation_vi.strip()[:300]
        bounty.rescued_at = datetime.now(timezone.utc)
        self._adjust_coins(
            user_id=user.id,
            delta=bounty.reward_coins,
            reason='Cứu bồ lỗi sai trong nhóm học',
            source_type='mistake_bounty',
            source_id=bounty.id,
            idempotency_key=f'bounty_rescue:{bounty.id}:{user.id}',
        )
        self.db.commit()
        return self.detail(user.id, group_id)
