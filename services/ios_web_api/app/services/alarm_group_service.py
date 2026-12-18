from __future__ import annotations

from datetime import datetime, time, timezone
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
    EvolvingFirestoreDoc,
    GroupMistakeBounty,
    GroupStudySchedule,
    GroupStudyScheduleMember,
    IosAlarmSyncState,
    User,
)
from app.envelope import AppError
from app.realtime import RealtimeHub
from app.repositories.alarm_group_repository import AlarmAndGroupRepository
from app.repositories.auth_repository import AuthRepository
from app.repositories.challenge_repository import ChallengeRepository
from app.services.shortcut_bundle_service import build_all_shortcuts_catalog
from app.schemas import (
    AlarmIosStatusBody,
    AlarmUpsertBody,
    GroupCreateBody,
    GroupInviteRespondBody,
    GroupJoinByCodeBody,
    GroupScheduleAcceptBody,
    GroupScheduleCreateBody,
    MistakeBountyCreateBody,
    MistakeBountyRescueBody,
)
from app.security import (
    SUBJECT_TOPICS_CATALOG,
    build_ics_calendar_alarm,
    build_ios_shortcut_url,
    clean_student_text,
    subject_label_vi,
)
from app.services.challenge_service import (
    ChallengeService,
    grade_question_submission,
    strip_public_question,
)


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
    def __init__(
        self,
        db: Session,
        cfg: IosWebApiSettings,
        hub: RealtimeHub,
        public_base_url: str | None = None,
    ) -> None:
        self.db = db
        self.cfg = cfg
        self.hub = hub
        self._override_public_base_url = (public_base_url or '').strip().rstrip('/')
        self.repo = AlarmAndGroupRepository(db)
        self.auth_repo = AuthRepository(db)
        self.challenge_repo = ChallengeRepository(db)

    def _public_base_url(self) -> str:
        if self._override_public_base_url:
            return self._override_public_base_url
        return self.cfg.ios_web_public_url.rstrip('/')

    def _resolve_tz(self, tz_name: str = 'Asia/Ho_Chi_Minh') -> ZoneInfo:
        try:
            return ZoneInfo(tz_name or 'Asia/Ho_Chi_Minh')
        except ZoneInfoNotFoundError:
            return ZoneInfo('Asia/Ho_Chi_Minh')

    def today_local_date(self, tz_name: str = 'Asia/Ho_Chi_Minh') -> str:
        tz = self._resolve_tz(tz_name)
        return datetime.now(timezone.utc).astimezone(tz).date().isoformat()

    def today_start_utc(self, tz_name: str = 'Asia/Ho_Chi_Minh') -> datetime:
        tz = self._resolve_tz(tz_name)
        local_today = datetime.now(timezone.utc).astimezone(tz).date()
        return datetime.combine(local_today, time.min, tzinfo=tz).astimezone(timezone.utc)

    def _alarm_callback_url(self, alarm_id: str) -> str:
        base_pub = self._public_base_url()
        return f'{base_pub}/?shortcutConfirmed=1&alarmId={alarm_id}'

    def build_shortcut_config(self, user: User) -> dict[str, Any]:
        base_pub = self._public_base_url()
        test_cb = f'{base_pub}/?shortcutConfirmed=1&alarmId=test_ping'
        test_url, _ = build_ios_shortcut_url(
            shortcut_name=self.cfg.ios_shortcut_name,
            local_time='06:00',
            label='Kiểm tra chuông MindClock',
            user_id=user.id,
            callback_url=test_cb,
        )
        catalog_bundle = build_all_shortcuts_catalog(
            cfg=self.cfg,
            public_base_url=base_pub,
            user_id=user.id,
            db=self.db,
        )
        icloud_links = catalog_bundle.get('icloudLinks') or {}
        alarm_icloud_url = str(icloud_links.get('alarm_sync') or '').strip()
        return {
            'shortcutName': self.cfg.ios_shortcut_name,
            'icloudInstallUrl': alarm_icloud_url,
            'hasIcloudLink': bool(alarm_icloud_url),
            'mobileconfigUrl': catalog_bundle['mobileconfigUrl'],
            'createShortcutUrl': 'shortcuts://create-shortcut',
            'testShortcutUrl': test_url,
            'automationWakeUrl': f'{base_pub}/?action=start-challenge&alarmId=morning_default',
            'webcalFeedUrl': catalog_bundle['webcalFeedUrl'],
            'httpsFeedUrl': catalog_bundle['httpsFeedUrl'],
            'shortcutsCatalog': catalog_bundle['shortcuts'],
            'autoRecipeStepsVi': [
                'Bấm Nhận phím tắt (hoặc Cài biểu tượng) để ghim nhanh lên máy.',
                'Chạm chạy thử 1 lần và chọn Luôn cho phép.',
                'Mọi giờ chuông cá nhân và hẹn học nhóm sẽ tự nối sang Đồng hồ.',
            ],
        }

    def get_full_hub(self, user: User) -> dict[str, Any]:
        local_date = self.today_local_date(user.time_zone)
        day_start = self.today_start_utc(user.time_zone)

        alarm_rows = self.repo.list_user_alarms_with_ios_state(user.id)
        alarms_wire = [self._serialize_alarm(user, alarm, state) for alarm, state in alarm_rows]

        groups = self.repo.list_active_groups_for_user(user.id)
        group_ids = [g.id for g in groups]
        members_by_group = self.repo.batch_load_group_members(group_ids)
        all_member_ids = sorted(
            {u.id for grp_list in members_by_group.values() for _, u in grp_list}
        )
        personalization_by_uid: dict[str, dict[str, Any]] = {}
        if all_member_ids:
            for p_row in self.db.scalars(
                select(EvolvingFirestoreDoc).where(
                    EvolvingFirestoreDoc.collection_name == 'user_personalization',
                    EvolvingFirestoreDoc.doc_id.in_(all_member_ids),
                )
            ):
                if isinstance(p_row.payload_json, dict):
                    personalization_by_uid[p_row.doc_id] = p_row.payload_json
        awake_today_ids = self.repo.batch_load_awake_users_today(
            group_ids, all_member_ids, local_date
        )
        schedules_by_group, sched_members_by_id = self.repo.batch_load_group_schedules(group_ids)
        bounties_by_group = self.repo.batch_load_group_bounties(group_ids)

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
                m_pdoc = personalization_by_uid.get(m_user.id, {})
                raw_av = str(m_pdoc.get('avatarId') or 'avatar_sunrise').strip()
                norm_av = raw_av if raw_av.startswith('avatar_') else f'avatar_{raw_av}'
                members_wire.append(
                    {
                        'userId': m_user.id,
                        'alias': m_user.alias,
                        'avatarId': norm_av,
                        'customAvatarUrl': str(m_pdoc.get('customAvatarUrl') or ''),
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
                my_staked_coins = 0
                staked_member_count = 0
                participants_wire = []
                for sm, s_user in sm_rows:
                    done_today = sm.last_completed_date == local_date or (s_user.id in awake_today_ids)
                    if sm.staked_coins > 0:
                        staked_member_count += 1
                    if s_user.id == user.id:
                        my_decision = sm.decision
                        my_ios_status = sm.ios_sync_status
                        my_linked_alarm_id = sm.linked_alarm_id
                        my_staked_coins = sm.staked_coins
                    participants_wire.append(
                        {
                            'userId': s_user.id,
                            'alias': s_user.alias,
                            'decision': sm.decision,
                            'stakedCoins': sm.staked_coins,
                            'completedToday': done_today,
                            'statusLabelVi': (
                                'Đã dậy & hoàn thành'
                                if done_today
                                else ('Đã góp kèo' if sm.decision == 'accepted' else 'Chờ nhận kèo')
                            ),
                        }
                    )

                cb_url = self._alarm_callback_url(my_linked_alarm_id or sched.id)
                sc_url, _ = build_ios_shortcut_url(
                    shortcut_name=self.cfg.ios_shortcut_name,
                    local_time=sched.local_time,
                    label=f'{grp.name} · {subject_label_vi(sched.subject_code)}',
                    user_id=user.id,
                    callback_url=cb_url,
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
                    'stakeCoins': sched.stake_coins,
                    'potTotalCoins': sched.pot_total_coins,
                    'stakedMemberCount': staked_member_count,
                    'myStakedCoins': my_staked_coins,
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

            grp_bounties_wire = [
                self._serialize_bounty(b, author, rescuer, viewer_id=user.id)
                for b, author, rescuer in bounties_by_group.get(grp.id, [])
            ]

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
                    'bounties': grp_bounties_wire,
                }
            )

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

        active_shift = self.repo.get_active_focus_shift(user.id)
        shift_svc = ChallengeService(self.db, self.cfg, self.hub)
        from app.services.auth_service import AuthService

        return {
            'user': AuthService(self.db, self.cfg).serialize_user(user),
            'localDate': local_date,
            'walletCoins': self.repo.get_wallet_coins(user.id),
            'todayFocusMinutes': self.repo.get_today_focus_minutes(user.id, day_start),
            'topicCatalog': SUBJECT_TOPICS_CATALOG,
            'activeFocusShift': (
                shift_svc.serialize_focus_shift(active_shift) if active_shift else None
            ),
            'shortcutConfig': self.build_shortcut_config(user),
            'alarms': alarms_wire,
            'groups': groups_wire,
            'incomingGroupInvites': invites_wire,
            'incomingStudyPacts': incoming_schedule_pacts,
        }

    def export_alarm_ics(self, user: User, alarm_id: str) -> tuple[str, str]:
        alarm = self.repo.get_alarm(alarm_id)
        if alarm is None or alarm.user_id != user.id:
            raise AppError(404, 'ALARM_NOT_FOUND', 'Không tìm thấy báo thức để tải lịch.')
        ios_st = self.db.scalar(
            select(IosAlarmSyncState).where(
                IosAlarmSyncState.user_id == user.id,
                IosAlarmSyncState.alarm_id == alarm.id,
            )
        )
        label = _extract_label_from_payload(
            ios_st.last_shortcut_payload if ios_st else '',
            'Báo thức học MindClock',
        )
        wake_url = f"{self._public_base_url()}/?action=start-challenge&alarmId={alarm.id}"
        ics_body = build_ics_calendar_alarm(
            alarm_id=alarm.id,
            local_time=alarm.local_time,
            label=label,
            wake_url=wake_url,
            local_date_ymd=self.today_local_date(alarm.time_zone),
        )
        return ics_body, f'mindclock-{alarm.local_time.replace(":", "")}.ics'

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

        mode = body.challenge_mode or 'short_review'
        snooze = (body.snooze_minutes or 5) if mode == 'normal' else None
        alarm = Alarm(
            user_id=user.id,
            local_time=body.local_time,
            time_zone=body.time_zone or user.time_zone or 'Asia/Ho_Chi_Minh',
            weekdays_json=body.weekdays,
            enabled=body.enabled,
            challenge_mode=mode,
            snooze_minutes=snooze,
            revision=1,
        )
        self.db.add(alarm)
        self.db.flush()

        base_label = body.label.strip() or ('Chuông nhắc' if mode == 'normal' else 'Báo thức học sáng')
        subj_vi = subject_label_vi(body.subject_code)
        label = (
            base_label
            if mode == 'normal' or subj_vi.lower() in base_label.lower()
            else f'{base_label} · {subj_vi}'
        )
        _, payload_text = build_ios_shortcut_url(
            shortcut_name=self.cfg.ios_shortcut_name,
            local_time=alarm.local_time,
            label=label,
            user_id=user.id,
            callback_url=self._alarm_callback_url(alarm.id),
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
        mode = body.challenge_mode or alarm.challenge_mode or 'short_review'
        alarm.local_time = body.local_time
        alarm.weekdays_json = body.weekdays
        alarm.enabled = body.enabled
        alarm.challenge_mode = mode
        alarm.snooze_minutes = (body.snooze_minutes or 5) if mode == 'normal' else None
        alarm.time_zone = body.time_zone or alarm.time_zone
        alarm.revision += 1

        base_label = body.label.strip() or ('Chuông nhắc' if mode == 'normal' else 'Báo thức học bài')
        subj_vi = subject_label_vi(body.subject_code)
        label = (
            base_label
            if mode == 'normal' or subj_vi.lower() in base_label.lower()
            else f'{base_label} · {subj_vi}'
        )
        _, payload_text = build_ios_shortcut_url(
            shortcut_name=self.cfg.ios_shortcut_name,
            local_time=alarm.local_time,
            label=label,
            user_id=user.id,
            callback_url=self._alarm_callback_url(alarm.id),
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
        if alarm_id == 'test_ping':
            return {'alarmId': 'test_ping', 'iosSyncStatus': body.status}
        alarm = self.repo.get_alarm(alarm_id)
        if alarm is None or alarm.user_id != user.id:
            raise AppError(404, 'ALARM_NOT_FOUND', 'Không tìm thấy báo thức.')
        ios_state = self.repo.upsert_ios_sync_state(
            user_id=user.id,
            alarm_id=alarm.id,
            shortcut_name=self.cfg.ios_shortcut_name,
            sync_status=body.status,
        )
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
            {'groupId': grp.id, 'groupName': grp.name, 'alias': user.alias},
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
        stake = int(body.stake_coins)
        sched = GroupStudySchedule(
            group_id=group_id,
            creator_user_id=user.id,
            local_time=body.local_time,
            time_zone=user.time_zone or 'Asia/Ho_Chi_Minh',
            weekdays_json=weekdays,
            subject_code=body.subject_code.strip().upper() or 'TOAN',
            label=body.label.strip() or f'Học cùng {grp.name}',
            stake_coins=stake,
            pot_total_coins=0,
            status='active',
        )
        self.db.add(sched)
        self.db.flush()

        wallet_after = self.repo.get_wallet_coins(user.id)
        if stake > 0:
            wallet_after = self.repo.adjust_wallet_coins_atomic(
                user_id=user.id,
                delta=-stake,
                reason=f'Góp Hũ Kèo hẹn học nhóm {grp.name} ({sched.local_time})',
                source_type='group_schedule_pot',
                source_id=sched.id,
                idempotency_key=f'pact_stake:{sched.id}:{user.id}',
            )
            sched.pot_total_coins += stake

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
            callback_url=self._alarm_callback_url(creator_alarm.id),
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
                    staked_coins=stake if is_creator else 0,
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
                'stakeCoins': stake,
                'potTotalCoins': sched.pot_total_coins,
            },
        )
        return {
            'scheduleId': sched.id,
            'alarmId': creator_alarm.id,
            'localTime': sched.local_time,
            'stakeCoins': stake,
            'potTotalCoins': sched.pot_total_coins,
            'walletCoins': wallet_after,
            'shortcutUrl': sc_url,
            'iosSyncStatus': 'pending_confirm',
        }

    async def accept_group_schedule(
        self, user: User, schedule_id: str, body: GroupScheduleAcceptBody
    ) -> dict[str, Any]:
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

        wallet_after = self.repo.get_wallet_coins(user.id)
        if sched.stake_coins > 0 and sm.staked_coins == 0:
            wallet_after = self.repo.adjust_wallet_coins_atomic(
                user_id=user.id,
                delta=-sched.stake_coins,
                reason=f'Góp Hũ Kèo hẹn học cùng {grp.name} ({sched.local_time})',
                source_type='group_schedule_pot',
                source_id=sched.id,
                idempotency_key=f'pact_stake:{sched.id}:{user.id}',
            )
            sm.staked_coins = sched.stake_coins
            sched.pot_total_coins += sched.stake_coins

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
            callback_url=self._alarm_callback_url(linked_alarm.id),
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
                'groupName': grp.name,
                'userId': user.id,
                'alias': user.alias,
                'localTime': final_time,
                'stakeCoins': sm.staked_coins,
                'potTotalCoins': sched.pot_total_coins,
            },
        )
        return {
            'status': 'accepted',
            'scheduleId': sched.id,
            'alarmId': linked_alarm.id,
            'localTime': final_time,
            'stakeCoins': sm.staked_coins,
            'potTotalCoins': sched.pot_total_coins,
            'walletCoins': wallet_after,
            'shortcutUrl': sc_url,
            'iosSyncStatus': 'pending_confirm',
            'iosSyncLabelVi': _ios_status_label_vi('pending_confirm'),
        }

    async def create_mistake_bounty(
        self,
        user: User,
        group_id: str,
        body: MistakeBountyCreateBody,
    ) -> dict[str, Any]:
        member_ids = self._group_member_user_ids(group_id)
        if user.id not in member_ids:
            raise AppError(403, 'FORBIDDEN_GROUP', 'Bạn chưa ở trong nhóm này.')
        grp = self.db.get(CommitmentGroup, group_id)
        if grp is None:
            raise AppError(404, 'GROUP_NOT_FOUND', 'Không tìm thấy nhóm.')

        q = self.challenge_repo.find_question_by_id(body.question_id)
        if q is None:
            raise AppError(404, 'QUESTION_NOT_FOUND', 'Không tìm thấy câu hỏi bạn muốn nhờ nhóm cứu bồ.')

        open_same = self.db.scalar(
            select(GroupMistakeBounty).where(
                GroupMistakeBounty.group_id == group_id,
                GroupMistakeBounty.author_user_id == user.id,
                GroupMistakeBounty.question_id == body.question_id,
                GroupMistakeBounty.status == 'open',
            )
        )
        if open_same is not None:
            return self._serialize_bounty(open_same, user, None, viewer_id=user.id)

        bounty = GroupMistakeBounty(
            group_id=group_id,
            author_user_id=user.id,
            subject_code=str(q.get('subjectCode') or 'TOAN'),
            topic_label_vi=clean_student_text(str(q.get('topicTitleVi') or 'Câu hỏi cần gỡ rối'))[:120],
            question_id=str(q['questionId']),
            prompt_excerpt=clean_student_text(str(q.get('prompt') or ''))[:400],
            question_payload_json=q,
            reward_coins=15,
            status='open',
        )
        self.db.add(bounty)
        self.db.commit()

        wire = self._serialize_bounty(bounty, user, None, viewer_id=user.id)
        await self.hub.publish_to_users(
            member_ids,
            'mistake_bounty_created',
            {
                'groupId': grp.id,
                'groupName': grp.name,
                'bountyId': bounty.id,
                'authorAlias': user.alias,
                'subjectLabelVi': subject_label_vi(bounty.subject_code),
                'rewardCoins': bounty.reward_coins,
            },
        )
        return wire

    async def rescue_mistake_bounty(
        self,
        user: User,
        group_id: str,
        bounty_id: str,
        body: MistakeBountyRescueBody,
    ) -> dict[str, Any]:
        member_ids = self._group_member_user_ids(group_id)
        if user.id not in member_ids:
            raise AppError(403, 'FORBIDDEN_GROUP', 'Bạn chưa ở trong nhóm này.')
        grp = self.db.get(CommitmentGroup, group_id)
        bounty = self.db.get(GroupMistakeBounty, bounty_id)
        if grp is None or bounty is None or bounty.group_id != group_id:
            raise AppError(404, 'BOUNTY_NOT_FOUND', 'Không tìm thấy câu cần cứu bồ.')
        if bounty.author_user_id == user.id:
            raise AppError(
                422,
                'SELF_RESCUE_FORBIDDEN',
                'Bạn không thể tự nhận thưởng câu do chính mình đăng nhờ nhóm.',
            )
        if bounty.status != 'open':
            raise AppError(409, 'BOUNTY_ALREADY_RESCUED', 'Câu này vừa được một bạn khác trong nhóm giải cứu rồi!')

        clean_note = clean_student_text(body.explanation_vi).strip()
        if len(clean_note) < 8:
            raise AppError(422, 'EXPLANATION_TOO_SHORT', 'Bạn hãy viết ngắn gọn 1-2 dòng cách giải để bạn mình hiểu bài nhé.')

        q = bounty.question_payload_json or self.challenge_repo.find_question_by_id(bounty.question_id)
        if not q:
            raise AppError(404, 'QUESTION_NOT_FOUND', 'Dữ liệu câu hỏi không còn khả dụng.')

        is_ok, feedback_vi = grade_question_submission(
            q,
            chosen_option_index=body.chosen_option_index,
            true_false_choices=body.true_false_choices,
            short_answer_text=body.short_answer_text,
        )
        if not is_ok:
            raise AppError(422, 'WRONG_RESCUE_ANSWER', f'Chưa nhận cứu bồ được: {feedback_vi}')

        bounty.status = 'rescued'
        bounty.rescuer_user_id = user.id
        bounty.rescuer_note_vi = clean_note
        bounty.rescued_at = datetime.now(timezone.utc)

        wallet_after = self.repo.adjust_wallet_coins_atomic(
            user_id=user.id,
            delta=bounty.reward_coins,
            reason=f'Cứu bồ câu {subject_label_vi(bounty.subject_code)} trong nhóm {grp.name}',
            source_type='mistake_bounty',
            source_id=bounty.id,
            idempotency_key=f'bounty_rescue:{bounty.id}:{user.id}',
        )
        author = self.db.get(User, bounty.author_user_id) or user
        self.db.commit()

        wire = self._serialize_bounty(bounty, author, user, viewer_id=user.id)
        await self.hub.publish_to_users(
            member_ids,
            'mistake_bounty_rescued',
            {
                'groupId': grp.id,
                'groupName': grp.name,
                'bountyId': bounty.id,
                'authorUserId': bounty.author_user_id,
                'authorAlias': author.alias,
                'rescuerAlias': user.alias,
                'rewardCoins': bounty.reward_coins,
                'subjectLabelVi': subject_label_vi(bounty.subject_code),
            },
        )
        return {
            'bounty': wire,
            'rewardCoins': bounty.reward_coins,
            'walletCoins': wallet_after,
            'messageVi': f'Giải cứu chính xác! Cộng +{bounty.reward_coins} Xu và đã gửi lời giải cho {author.alias}.',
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

    def _serialize_bounty(
        self,
        bounty: GroupMistakeBounty,
        author: User,
        rescuer: User | None,
        *,
        viewer_id: str,
    ) -> dict[str, Any]:
        q_raw = bounty.question_payload_json or {}
        public_q = strip_public_question(q_raw) if q_raw.get('questionId') else None
        return {
            'bountyId': bounty.id,
            'groupId': bounty.group_id,
            'authorUserId': author.id,
            'authorAlias': author.alias,
            'isMine': author.id == viewer_id,
            'subjectCode': bounty.subject_code,
            'subjectLabelVi': subject_label_vi(bounty.subject_code),
            'topicLabelVi': bounty.topic_label_vi,
            'questionId': bounty.question_id,
            'promptExcerpt': bounty.prompt_excerpt,
            'question': public_q,
            'rewardCoins': bounty.reward_coins,
            'status': bounty.status,
            'rescuerAlias': rescuer.alias if rescuer else None,
            'rescuerNoteVi': bounty.rescuer_note_vi or None,
            'createdAt': bounty.created_at.isoformat(),
            'rescuedAt': bounty.rescued_at.isoformat() if bounty.rescued_at else None,
        }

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
            callback_url=self._alarm_callback_url(alarm.id),
        )
        resolved_subj = 'TOAN'
        low_label = label.lower()
        for code, vi_name in (
            ('AUTO', 'tự động theo tkb'),
            ('AUTO', 'theo lịch học'),
            ('VAT_LY', 'vật lí'),
            ('HOA_HOC', 'hóa học'),
            ('SINH_HOC', 'sinh học'),
            ('NGU_VAN', 'ngữ văn'),
            ('TIENG_ANH', 'tiếng anh'),
            ('LICH_SU', 'lịch sử'),
            ('DIA_LY', 'địa lí'),
            ('TIN_HOC', 'tin học'),
            ('CONG_NGHE_NN', 'công nghệ (nông nghiệp)'),
            ('CONG_NGHE_NN', 'nông nghiệp'),
            ('CONG_NGHE_NN', 'trồng trọt'),
            ('CONG_NGHE_NN', 'chăn nuôi'),
            ('CONG_NGHE_CN', 'công nghệ (công nghiệp)'),
            ('CONG_NGHE_CN', 'công nghệ'),
            ('GDKT_PL', 'kinh tế'),
            ('TOAN', 'toán'),
        ):
            if vi_name in low_label:
                resolved_subj = code
                break
        mode = (alarm.challenge_mode or 'short_review').strip()
        weekdays_out = (
            list(alarm.weekdays_json)
            if alarm.weekdays_json is not None
            else [1, 2, 3, 4, 5, 6, 7]
        )
        return {
            'alarmId': alarm.id,
            'localTime': alarm.local_time,
            'timeZone': alarm.time_zone,
            'weekdays': weekdays_out,
            'enabled': alarm.enabled,
            'label': label,
            'subjectCode': resolved_subj,
            'challengeMode': mode,
            'snoozeMinutes': alarm.snooze_minutes if mode == 'normal' else None,
            'revision': alarm.revision,
            'iosSyncStatus': status_code,
            'iosSyncLabelVi': _ios_status_label_vi(status_code),
            'shortcutUrl': sc_url,
            'icsDownloadUrl': f'/api/v1/alarms/{alarm.id}/calendar.ics',
            'wakeChallengeUrl': (
                f"{self._public_base_url()}/?action=start-challenge&alarmId={alarm.id}"
            ),
        }
