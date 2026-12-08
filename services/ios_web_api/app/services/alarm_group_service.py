from __future__ import annotations

from datetime import datetime, timezone
from typing import Any
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config import IosWebApiSettings
from app.db import (
    Alarm,
    CommitmentGroup,
    CommitmentGroupInvite,
    CommitmentGroupMember,
    GroupStudySchedule,
    GroupStudyScheduleMember,
    IosAlarmSyncState,
    User,
)
from app.envelope import AppError
from app.realtime import RealtimeHub
from app.repositories.alarm_group_repository import AlarmAndGroupRepository
from app.repositories.auth_repository import AuthRepository
from app.schemas import (
    AlarmIosStatusBody,
    AlarmUpsertBody,
    GroupCreateBody,
    GroupInviteRespondBody,
    GroupJoinByCodeBody,
    GroupScheduleAcceptBody,
    GroupScheduleCreateBody,
)
from app.security import build_ios_shortcut_url, subject_label_vi


def _hhmm_to_minutes(hhmm: str) -> int:
    parts = hhmm.strip().split(':')
    if len(parts) != 2:
        return 0
    return int(parts[0]) * 60 + int(parts[1])


def _minutes_to_hhmm(total_min: int) -> str:
    wrapped = total_min % (24 * 60)
    return f'{wrapped // 60:02d}:{wrapped % 60:02d}'


def _ios_status_label_vi(status: str) -> str:
    if status == 'synced':
        return 'Đã đồng bộ với Đồng hồ iPhone'
    if status == 'pending_confirm':
        return 'Chờ xác nhận trên iPhone'
    return 'Chưa cài trên iPhone'


def _extract_label_from_payload(payload_text: str, default_label: str = 'Báo thức học bài') -> str:
    if '|' in payload_text:
        parts = payload_text.split('|')
        if len(parts) >= 2 and parts[1].strip():
            return parts[1].strip()
    return default_label


class AlarmAndGroupService:
    def __init__(self, db: Session, cfg: IosWebApiSettings, hub: RealtimeHub) -> None:
        self.db = db
        self.cfg = cfg
        self.hub = hub
        self.repo = AlarmAndGroupRepository(db)
        self.auth_repo = AuthRepository(db)

    def today_local_date(self, tz_name: str = 'Asia/Ho_Chi_Minh') -> str:
        try:
            tz = ZoneInfo(tz_name or 'Asia/Ho_Chi_Minh')
        except ZoneInfoNotFoundError:
            tz = ZoneInfo('Asia/Ho_Chi_Minh')
        return datetime.now(timezone.utc).astimezone(tz).date().isoformat()

    def build_shortcut_config(self, user: User) -> dict[str, Any]:
        test_url, _ = build_ios_shortcut_url(
            shortcut_name=self.cfg.ios_shortcut_name,
            local_time='06:00',
            label='Chạy thử MindClock',
            user_id=user.id,
        )
        base_pub = self.cfg.ios_web_public_url.rstrip('/')
        return {
            'shortcutName': self.cfg.ios_shortcut_name,
            'icloudInstallUrl': self.cfg.ios_shortcut_icloud_url.strip(),
            'hasIcloudLink': bool(self.cfg.ios_shortcut_icloud_url.strip()),
            'testShortcutUrl': test_url,
            'automationWakeUrl': f'{base_pub}/?action=start-challenge&alarmId=morning_default',
        }

    def get_full_hub(self, user: User) -> dict[str, Any]:
        local_date = self.today_local_date(user.time_zone)

        # 1. Báo thức cá nhân (1 query OUTER JOIN)
        alarm_rows = self.repo.list_user_alarms_with_ios_state(user.id)
        alarms_wire = [self._serialize_alarm(user, alarm, state) for alarm, state in alarm_rows]

        # 2. Nhóm học tập & thành viên & trạng thái thức dậy hôm nay (Zero N+1)
        groups = self.repo.list_active_groups_for_user(user.id)
        group_ids = [g.id for g in groups]
        members_by_group = self.repo.batch_load_group_members(group_ids)
        all_member_ids = sorted(
            {u.id for grp_list in members_by_group.values() for _, u in grp_list}
        )
        awake_today_ids = self.repo.batch_load_awake_users_today(
            group_ids, all_member_ids, local_date
        )
        schedules_by_group, sched_members_by_id = self.repo.batch_load_group_schedules(group_ids)

        groups_wire: list[dict[str, Any]] = []
        incoming_schedule_pacts: list[dict[str, Any]] = []

        for grp in groups:
            grp_members_raw = members_by_group.get(grp.id, [])
            members_wire = []
            awake_count = 0
            for m_row, m_user in grp_members_raw:
                is_awake = m_user.id in awake_today_ids
                if is_awake:
                    awake_count += 1
                members_wire.append(
                    {
                        'userId': m_user.id,
                        'alias': m_user.alias,
                        'role': m_row.role,
                        'isSelf': m_user.id == user.id,
                        'awakeToday': is_awake,
                        'awakeLabelVi': 'Đã dậy & hoàn thành' if is_awake else 'Đang chờ dậy',
                    }
                )

            grp_schedules_wire = []
            for sched, creator in schedules_by_group.get(grp.id, []):
                sm_rows = sched_members_by_id.get(sched.id, [])
                my_decision = 'pending'
                my_ios_status = 'not_installed'
                my_linked_alarm_id: str | None = None
                participants_wire = []
                for sm, s_user in sm_rows:
                    done_today = sm.last_completed_date == local_date or (s_user.id in awake_today_ids)
                    if s_user.id == user.id:
                        my_decision = sm.decision
                        my_ios_status = sm.ios_sync_status
                        my_linked_alarm_id = sm.linked_alarm_id
                    participants_wire.append(
                        {
                            'userId': s_user.id,
                            'alias': s_user.alias,
                            'decision': sm.decision,
                            'completedToday': done_today,
                            'statusLabelVi': (
                                'Đã dậy & hoàn thành'
                                if done_today
                                else ('Đã nhận kèo' if sm.decision == 'accepted' else 'Chờ nhận kèo')
                            ),
                        }
                    )

                sc_url, _ = build_ios_shortcut_url(
                    shortcut_name=self.cfg.ios_shortcut_name,
                    local_time=sched.local_time,
                    label=f'{grp.name} · {subject_label_vi(sched.subject_code)}',
                    user_id=user.id,
                )
                item_wire = {
                    'scheduleId': sched.id,
                    'groupId': grp.id,
                    'groupName': grp.name,
                    'creatorUserId': creator.id,
                    'creatorAlias': creator.alias,
                    'localTime': sched.local_time,
                    'weekdays': list(sched.weekdays_json or [1, 2, 3, 4, 5, 6, 7]),
                    'subjectCode': sched.subject_code,
                    'subjectLabelVi': subject_label_vi(sched.subject_code),
                    'label': sched.label,
                    'myDecision': my_decision,
                    'myLinkedAlarmId': my_linked_alarm_id,
                    'iosSyncStatus': my_ios_status,
                    'iosSyncLabelVi': _ios_status_label_vi(my_ios_status),
                    'shortcutUrl': sc_url,
                    'participants': participants_wire,
                }
                grp_schedules_wire.append(item_wire)
                if my_decision == 'pending' and creator.id != user.id:
                    incoming_schedule_pacts.append(item_wire)

            groups_wire.append(
                {
                    'groupId': grp.id,
                    'groupCode': grp.group_code,
                    'name': grp.name,
                    'petName': grp.pet_name,
                    'awakeCountToday': awake_count,
                    'memberCount': len(members_wire),
                    'allAwakeToday': len(members_wire) > 0 and awake_count == len(members_wire),
                    'members': members_wire,
                    'schedules': grp_schedules_wire,
                }
            )

        # 3. Lời mời vào nhóm từ bạn bè Android / iOS
        invites_raw = self.repo.list_incoming_group_invites(user.id)
        invites_wire = [
            {
                'inviteId': inv.id,
                'groupId': grp.id,
                'groupName': grp.name,
                'groupCode': grp.group_code,
                'inviterAlias': inviter.alias,
                'expiresAt': inv.expires_at.isoformat(),
            }
            for inv, grp, inviter in invites_raw
        ]

        return {
            'localDate': local_date,
            'shortcutConfig': self.build_shortcut_config(user),
            'alarms': alarms_wire,
            'groups': groups_wire,
            'incomingGroupInvites': invites_wire,
            'incomingStudyPacts': incoming_schedule_pacts,
        }

    async def create_alarm(
        self,
        user: User,
        body: AlarmUpsertBody,
        *,
        idempotency_key: str | None = None,
    ) -> dict[str, Any]:
        raw_payload = body.model_dump(by_alias=True)
        cached = self.auth_repo.lookup_idempotency(
            user_id=user.id,
            route='POST:/api/v1/alarms',
            key=idempotency_key,
            payload=raw_payload,
        )
        if cached is not None:
            return cached

        alarm = Alarm(
            user_id=user.id,
            local_time=body.local_time,
            time_zone=body.time_zone or user.time_zone or 'Asia/Ho_Chi_Minh',
            weekdays_json=body.weekdays,
            enabled=body.enabled,
            challenge_mode='short_review',
            snooze_minutes=None,
            revision=1,
        )
        self.db.add(alarm)
        self.db.flush()

        label = f'{body.label.strip()} · {subject_label_vi(body.subject_code)}'
        _, payload_text = build_ios_shortcut_url(
            shortcut_name=self.cfg.ios_shortcut_name,
            local_time=alarm.local_time,
            label=label,
            user_id=user.id,
        )
        ios_state = self.repo.upsert_ios_sync_state(
            user_id=user.id,
            alarm_id=alarm.id,
            shortcut_name=self.cfg.ios_shortcut_name,
            sync_status='pending_confirm' if alarm.enabled else 'not_installed',
            payload_text=payload_text,
        )
        wire = self._serialize_alarm(user, alarm, ios_state)
        self.auth_repo.save_idempotency(
            user_id=user.id,
            route='POST:/api/v1/alarms',
            key=idempotency_key,
            payload=raw_payload,
            response_json=wire,
        )
        self.db.commit()
        await self.hub.publish_to_users([user.id], 'alarm_updated', {'alarm': wire})
        return wire

    async def update_alarm(
        self, user: User, alarm_id: str, body: AlarmUpsertBody
    ) -> dict[str, Any]:
        alarm = self.repo.get_alarm(alarm_id)
        if alarm is None or alarm.user_id != user.id:
            raise AppError(404, 'ALARM_NOT_FOUND', 'Không tìm thấy báo thức này.')
        time_changed = alarm.local_time != body.local_time
        toggled_on = (not alarm.enabled) and body.enabled
        alarm.local_time = body.local_time
        alarm.weekdays_json = body.weekdays
        alarm.enabled = body.enabled
        alarm.time_zone = body.time_zone or alarm.time_zone
        alarm.revision += 1

        label = body.label.strip() or 'Báo thức học bài'
        _, payload_text = build_ios_shortcut_url(
            shortcut_name=self.cfg.ios_shortcut_name,
            local_time=alarm.local_time,
            label=label,
            user_id=user.id,
        )
        existing_state = self.db.scalar(
            select(IosAlarmSyncState).where(
                IosAlarmSyncState.user_id == user.id,
                IosAlarmSyncState.alarm_id == alarm.id,
            )
        )
        next_status = existing_state.sync_status if existing_state else 'not_installed'
        if not alarm.enabled:
            next_status = 'not_installed'
        elif time_changed or toggled_on:
            next_status = 'pending_confirm'

        ios_state = self.repo.upsert_ios_sync_state(
            user_id=user.id,
            alarm_id=alarm.id,
            shortcut_name=self.cfg.ios_shortcut_name,
            sync_status=next_status,
            payload_text=payload_text,
        )
        wire = self._serialize_alarm(user, alarm, ios_state)
        self.db.commit()
        await self.hub.publish_to_users([user.id], 'alarm_updated', {'alarm': wire})
        return wire

    async def delete_alarm(self, user: User, alarm_id: str) -> dict[str, Any]:
        alarm = self.repo.get_alarm(alarm_id)
        if alarm is None or alarm.user_id != user.id:
            raise AppError(404, 'ALARM_NOT_FOUND', 'Không tìm thấy báo thức cần xóa.')
        self.db.delete(alarm)
        self.db.commit()
        await self.hub.publish_to_users([user.id], 'alarm_deleted', {'alarmId': alarm_id})
        return {'deletedAlarmId': alarm_id}

    async def set_alarm_ios_status(
        self, user: User, alarm_id: str, body: AlarmIosStatusBody
    ) -> dict[str, Any]:
        alarm = self.repo.get_alarm(alarm_id)
        if alarm is None or alarm.user_id != user.id:
            raise AppError(404, 'ALARM_NOT_FOUND', 'Không tìm thấy báo thức.')
        ios_state = self.repo.upsert_ios_sync_state(
            user_id=user.id,
            alarm_id=alarm.id,
            shortcut_name=self.cfg.ios_shortcut_name,
            sync_status=body.status,
        )
        # Đồng bộ luôn trạng thái các kèo học nhóm nối với chuông này
        linked_rows = self.db.scalars(
            select(GroupStudyScheduleMember).where(
                GroupStudyScheduleMember.user_id == user.id,
                GroupStudyScheduleMember.linked_alarm_id == alarm.id,
            )
        ).all()
        for row in linked_rows:
            row.ios_sync_status = body.status
        wire = self._serialize_alarm(user, alarm, ios_state)
        self.db.commit()
        await self.hub.publish_to_users([user.id], 'alarm_ios_status_changed', {'alarm': wire})
        return wire

    async def create_group(self, user: User, body: GroupCreateBody) -> dict[str, Any]:
        active = self.repo.list_active_groups_for_user(user.id)
        if len(active) >= 3:
            raise AppError(409, 'GROUP_LIMIT', 'Mỗi bạn tham gia tối đa 3 nhóm học cùng lúc.')
        grp = self.repo.create_group(owner=user, name=body.name, pet_name=body.pet_name)
        self.db.commit()
        return {'groupId': grp.id, 'groupCode': grp.group_code, 'name': grp.name}

    async def join_group_by_code(self, user: User, body: GroupJoinByCodeBody) -> dict[str, Any]:
        try:
            grp = self.repo.join_group_by_code(user=user, group_code=body.group_code)
        except ValueError as exc:
            raise AppError(409, 'GROUP_FULL', 'Nhóm này đã đủ 4 thành viên.') from exc
        if grp is None:
            raise AppError(404, 'GROUP_NOT_FOUND', 'Mã nhóm chưa đúng hoặc nhóm không còn hoạt động.')

        # Thêm thành viên mới vào danh sách chờ nhận các kèo hẹn giờ đang mở của nhóm
        active_scheds = self.db.scalars(
            select(GroupStudySchedule).where(
                GroupStudySchedule.group_id == grp.id,
                GroupStudySchedule.status == 'active',
            )
        ).all()
        for sc in active_scheds:
            exists = self.db.scalar(
                select(GroupStudyScheduleMember).where(
                    GroupStudyScheduleMember.schedule_id == sc.id,
                    GroupStudyScheduleMember.user_id == user.id,
                )
            )
            if exists is None:
                self.db.add(
                    GroupStudyScheduleMember(
                        schedule_id=sc.id,
                        user_id=user.id,
                        decision='pending',
                        ios_sync_status='not_installed',
                    )
                )
        peer_ids = self._group_member_user_ids(grp.id)
        self.db.commit()
        await self.hub.publish_to_users(
            peer_ids,
            'group_member_joined',
            {'groupId': grp.id, 'alias': user.alias},
        )
        return {'groupId': grp.id, 'groupCode': grp.group_code, 'name': grp.name}

    async def respond_group_invite(
        self, user: User, invite_id: str, body: GroupInviteRespondBody
    ) -> dict[str, Any]:
        inv = self.db.get(CommitmentGroupInvite, invite_id)
        if inv is None or inv.recipient_id != user.id or inv.status != 'pending':
            raise AppError(404, 'INVITE_NOT_FOUND', 'Lời mời không tồn tại hoặc đã được xử lý.')
        now = datetime.now(timezone.utc)
        if body.decision == 'decline':
            inv.status = 'declined'
            inv.responded_at = now
            self.db.commit()
            return {'status': 'declined'}
        grp = self.db.get(CommitmentGroup, inv.group_id)
        if grp is None or grp.status != 'active':
            raise AppError(404, 'GROUP_NOT_FOUND', 'Nhóm không còn hoạt động.')
        await self.join_group_by_code(user, GroupJoinByCodeBody(groupCode=grp.group_code))
        inv.status = 'accepted'
        inv.responded_at = now
        self.db.commit()
        return {'status': 'accepted', 'groupId': grp.id}

    async def create_group_schedule(
        self, user: User, group_id: str, body: GroupScheduleCreateBody
    ) -> dict[str, Any]:
        member_ids = self._group_member_user_ids(group_id)
        if user.id not in member_ids:
            raise AppError(403, 'FORBIDDEN_GROUP', 'Bạn chưa phải thành viên của nhóm này.')
        grp = self.db.get(CommitmentGroup, group_id)
        if grp is None:
            raise AppError(404, 'GROUP_NOT_FOUND', 'Không tìm thấy nhóm.')

        weekdays = sorted({int(d) for d in body.weekdays if 1 <= int(d) <= 7}) or [1, 2, 3, 4, 5, 6, 7]
        sched = GroupStudySchedule(
            group_id=group_id,
            creator_user_id=user.id,
            local_time=body.local_time,
            time_zone=user.time_zone or 'Asia/Ho_Chi_Minh',
            weekdays_json=weekdays,
            subject_code=body.subject_code.strip().upper() or 'TOAN',
            label=body.label.strip() or f'Học cùng {grp.name}',
            status='active',
        )
        self.db.add(sched)
        self.db.flush()

        # Tự tạo báo thức liên kết cho người khởi tạo kèo
        alarm_label = f'{grp.name} · {subject_label_vi(sched.subject_code)}'
        creator_alarm = Alarm(
            user_id=user.id,
            local_time=sched.local_time,
            time_zone=sched.time_zone,
            weekdays_json=weekdays,
            enabled=True,
            challenge_mode='short_review',
            revision=1,
        )
        self.db.add(creator_alarm)
        self.db.flush()
        sc_url, payload_txt = build_ios_shortcut_url(
            shortcut_name=self.cfg.ios_shortcut_name,
            local_time=sched.local_time,
            label=alarm_label,
            user_id=user.id,
        )
        self.repo.upsert_ios_sync_state(
            user_id=user.id,
            alarm_id=creator_alarm.id,
            shortcut_name=self.cfg.ios_shortcut_name,
            sync_status='pending_confirm',
            payload_text=payload_txt,
        )

        now = datetime.now(timezone.utc)
        for uid in member_ids:
            is_creator = uid == user.id
            self.db.add(
                GroupStudyScheduleMember(
                    schedule_id=sched.id,
                    user_id=uid,
                    decision='accepted' if is_creator else 'pending',
                    linked_alarm_id=creator_alarm.id if is_creator else None,
                    ios_sync_status='pending_confirm' if is_creator else 'not_installed',
                    responded_at=now if is_creator else None,
                )
            )
        self.db.commit()

        await self.hub.publish_to_users(
            member_ids,
            'group_schedule_invited',
            {
                'scheduleId': sched.id,
                'groupId': grp.id,
                'groupName': grp.name,
                'creatorAlias': user.alias,
                'localTime': sched.local_time,
                'subjectLabelVi': subject_label_vi(sched.subject_code),
            },
        )
        return {
            'scheduleId': sched.id,
            'alarmId': creator_alarm.id,
            'localTime': sched.local_time,
            'shortcutUrl': sc_url,
            'iosSyncStatus': 'pending_confirm',
        }

    async def accept_group_schedule(
        self, user: User, schedule_id: str, body: GroupScheduleAcceptBody
    ) -> dict[str, Any]:
        """Xử lý nút 'Nhận kèo & Cài báo thức iPhone' kèm phát hiện trùng lịch ±15 phút."""
        sched = self.db.get(GroupStudySchedule, schedule_id)
        if sched is None or sched.status != 'active':
            raise AppError(404, 'SCHEDULE_NOT_FOUND', 'Lịch hẹn học này không còn hiệu lực.')
        grp = self.db.get(CommitmentGroup, sched.group_id)
        if grp is None:
            raise AppError(404, 'GROUP_NOT_FOUND', 'Không tìm thấy nhóm học.')

        sm = self.db.scalar(
            select(GroupStudyScheduleMember).where(
                GroupStudyScheduleMember.schedule_id == schedule_id,
                GroupStudyScheduleMember.user_id == user.id,
            )
        )
        if sm is None:
            raise AppError(403, 'NOT_IN_GROUP', 'Bạn không nằm trong danh sách nhóm của lịch hẹn này.')

        target_weekdays = set(sched.weekdays_json or [1, 2, 3, 4, 5, 6, 7])
        target_min = _hhmm_to_minutes(sched.local_time)

        # Kiểm tra trùng lịch ±15 phút với báo thức đang bật của người dùng
        existing_alarms = self.repo.list_user_alarms_with_ios_state(user.id)
        conflicting_alarm: Alarm | None = None
        conflicting_label = 'Báo thức sẵn có'
        for al, ios_st in existing_alarms:
            if not al.enabled or al.id == sm.linked_alarm_id:
                continue
            al_days = set(al.weekdays_json or [1, 2, 3, 4, 5, 6, 7])
            if not (al_days & target_weekdays):
                continue
            diff = abs(_hhmm_to_minutes(al.local_time) - target_min)
            circular_diff = min(diff, 1440 - diff)
            if circular_diff <= 15:
                conflicting_alarm = al
                conflicting_label = _extract_label_from_payload(
                    ios_st.last_shortcut_payload if ios_st else '',
                    'Báo thức cá nhân',
                )
                break

        shifted_time = _minutes_to_hhmm(target_min + 15)
        if conflicting_alarm is not None and body.conflict_resolution == 'check':
            return {
                'status': 'conflict_detected',
                'conflict': {
                    'existingAlarmId': conflicting_alarm.id,
                    'existingTime': conflicting_alarm.local_time,
                    'existingLabel': conflicting_label,
                    'incomingTime': sched.local_time,
                    'shiftedTime': shifted_time,
                    'messageVi': (
                        f'Bạn đang có chuông lúc {conflicting_alarm.local_time} ({conflicting_label}) '
                        f'sát với giờ hẹn {sched.local_time}. Chọn cách xử lý để chuông không kêu chồng nhau:'
                    ),
                },
            }

        final_time = sched.local_time
        alarm_label = f'{grp.name} · {subject_label_vi(sched.subject_code)}'
        linked_alarm: Alarm

        if conflicting_alarm is not None and body.conflict_resolution == 'merge':
            linked_alarm = conflicting_alarm
            final_time = conflicting_alarm.local_time
        else:
            if conflicting_alarm is not None and body.conflict_resolution == 'replace':
                conflicting_alarm.enabled = False
                conflicting_alarm.revision += 1
            elif body.conflict_resolution == 'shift_15m':
                final_time = shifted_time

            linked_alarm = Alarm(
                user_id=user.id,
                local_time=final_time,
                time_zone=sched.time_zone,
                weekdays_json=list(sched.weekdays_json or [1, 2, 3, 4, 5, 6, 7]),
                enabled=True,
                challenge_mode='short_review',
                revision=1,
            )
            self.db.add(linked_alarm)
            self.db.flush()

        sc_url, payload_txt = build_ios_shortcut_url(
            shortcut_name=self.cfg.ios_shortcut_name,
            local_time=final_time,
            label=alarm_label,
            user_id=user.id,
        )
        self.repo.upsert_ios_sync_state(
            user_id=user.id,
            alarm_id=linked_alarm.id,
            shortcut_name=self.cfg.ios_shortcut_name,
            sync_status='pending_confirm',
            payload_text=payload_txt,
        )

        sm.decision = 'accepted'
        sm.linked_alarm_id = linked_alarm.id
        sm.ios_sync_status = 'pending_confirm'
        sm.responded_at = datetime.now(timezone.utc)
        self.db.commit()

        peer_ids = self._group_member_user_ids(grp.id)
        await self.hub.publish_to_users(
            peer_ids,
            'group_schedule_accepted',
            {
                'scheduleId': sched.id,
                'groupId': grp.id,
                'userId': user.id,
                'alias': user.alias,
                'localTime': final_time,
            },
        )
        return {
            'status': 'accepted',
            'scheduleId': sched.id,
            'alarmId': linked_alarm.id,
            'localTime': final_time,
            'shortcutUrl': sc_url,
            'iosSyncStatus': 'pending_confirm',
            'iosSyncLabelVi': _ios_status_label_vi('pending_confirm'),
        }

    def list_wakeup_feed(self, user: User, *, cursor: str | None, limit: int) -> dict[str, Any]:
        groups = self.repo.list_active_groups_for_user(user.id)
        rows, next_cursor = self.repo.list_recent_wakeup_feed_cursor(
            [g.id for g in groups], cursor=cursor, limit=limit
        )
        return {
            'items': [
                {
                    'id': care.id,
                    'groupId': grp.id,
                    'groupName': grp.name,
                    'userId': usr.id,
                    'alias': usr.alias,
                    'localDate': care.local_date,
                    'statusLabelVi': 'Đã dậy & hoàn thành',
                    'createdAt': care.created_at.isoformat(),
                }
                for care, usr, grp in rows
            ],
            'nextCursor': next_cursor,
        }

    def _group_member_user_ids(self, group_id: str) -> list[str]:
        return list(
            self.db.scalars(
                select(CommitmentGroupMember.user_id).where(
                    CommitmentGroupMember.group_id == group_id,
                    CommitmentGroupMember.status == 'active',
                )
            ).all()
        )

    def _serialize_alarm(
        self,
        user: User,
        alarm: Alarm,
        ios_state: IosAlarmSyncState | None,
    ) -> dict[str, Any]:
        status_code = ios_state.sync_status if (ios_state and alarm.enabled) else 'not_installed'
        label = _extract_label_from_payload(
            ios_state.last_shortcut_payload if ios_state else '',
            'Báo thức học sáng',
        )
        sc_url, _ = build_ios_shortcut_url(
            shortcut_name=self.cfg.ios_shortcut_name,
            local_time=alarm.local_time,
            label=label,
            user_id=user.id,
        )
        return {
            'alarmId': alarm.id,
            'localTime': alarm.local_time,
            'timeZone': alarm.time_zone,
            'weekdays': list(alarm.weekdays_json or [1, 2, 3, 4, 5, 6, 7]),
            'enabled': alarm.enabled,
            'label': label,
            'revision': alarm.revision,
            'iosSyncStatus': status_code,
            'iosSyncLabelVi': _ios_status_label_vi(status_code),
            'shortcutUrl': sc_url,
            'wakeChallengeUrl': (
                f"{self.cfg.ios_web_public_url.rstrip('/')}/?action=start-challenge&alarmId={alarm.id}"
            ),
        }
