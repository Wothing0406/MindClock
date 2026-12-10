from __future__ import annotations

import hashlib
import hmac
import plistlib
from datetime import datetime, timezone
from typing import Any
from urllib.parse import quote

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config import IosWebApiSettings
from app.db import (
    Alarm,
    CommitmentGroup,
    GroupStudySchedule,
    GroupStudyScheduleMember,
    IosAlarmSyncState,
    User,
)
from app.envelope import AppError
from app.security import build_ios_shortcut_url, subject_label_vi

_ISO_WEEKDAY_TO_BYDAY: dict[int, str] = {
    1: 'MO',
    2: 'TU',
    3: 'WE',
    4: 'TH',
    5: 'FR',
    6: 'SA',
    7: 'SU',
}


def _unwrap_secret(secret: Any) -> str:
    if hasattr(secret, 'get_secret_value'):
        return str(secret.get_secret_value() or 'mindclock-feed-secret')
    return str(secret or 'mindclock-feed-secret')


def issue_calendar_feed_token(user_id: str, secret: Any) -> str:
    uid = (user_id or '').strip()
    raw_secret = _unwrap_secret(secret)
    mac = hmac.new(
        raw_secret.encode('utf-8'),
        f'mc-cal-feed:{uid}'.encode('utf-8'),
        hashlib.sha256,
    ).hexdigest()[:32]
    return f'{uid}.{mac}'


def verify_calendar_feed_token(raw_token: str, secret: Any) -> str | None:
    tok = (raw_token or '').strip()
    if '.' not in tok:
        return None
    uid, sig = tok.rsplit('.', 1)
    if not uid or not sig:
        return None
    expected = issue_calendar_feed_token(uid, secret).rsplit('.', 1)[1]
    if not hmac.compare_digest(sig, expected):
        return None
    return uid


def build_pwa_manifest_shortcuts() -> list[dict[str, Any]]:
    icon_ref = [{'src': '/icons/icon-192.png', 'sizes': '192x192', 'type': 'image/png'}]
    return [
        {
            'name': 'Mở câu hỏi sáng',
            'short_name': 'Câu hỏi sáng',
            'url': '/?action=start-challenge&alarmId=morning_default',
            'icons': icon_ref,
        },
        {
            'name': 'Vào bàn đốt giờ',
            'short_name': 'Bàn đốt giờ',
            'url': '/?action=start-focus',
            'icons': icon_ref,
        },
        {
            'name': 'Vào phòng thi chuẩn',
            'short_name': 'Phòng thi',
            'url': '/?action=start-exam',
            'icons': icon_ref,
        },
        {
            'name': 'Mở nhóm giữ chuỗi',
            'short_name': 'Nhóm chuỗi',
            'url': '/?action=open-group',
            'icons': icon_ref,
        },
        {
            'name': 'Vào Quán Cafe',
            'short_name': 'Game Cafe',
            'url': '/?action=open-cafe',
            'icons': icon_ref,
        },
    ]


def _to_webcal_url(https_url: str) -> str:
    if https_url.startswith('https://'):
        return 'webcal://' + https_url[len('https://') :]
    if https_url.startswith('http://'):
        return 'webcal://' + https_url[len('http://') :]
    return https_url


def build_all_shortcuts_catalog(
    *,
    cfg: IosWebApiSettings,
    public_base_url: str,
    user_id: str,
) -> dict[str, Any]:
    base_pub = (public_base_url or cfg.ios_web_public_url).rstrip('/')
    feed_tok = issue_calendar_feed_token(user_id, cfg.local_auth_jwt_secret)
    https_feed_url = f'{base_pub}/api/v1/shortcuts/alarms-feed.ics?token={quote(feed_tok)}'
    webcal_feed_url = _to_webcal_url(https_feed_url)

    test_cb = f'{base_pub}/?shortcutConfirmed=1&alarmId=test_ping'
    alarm_test_run_url, _ = build_ios_shortcut_url(
        shortcut_name=cfg.ios_shortcut_name,
        local_time='06:00',
        label='Chuông học sáng MindClock',
        user_id=user_id,
        callback_url=test_cb,
    )

    items: list[dict[str, Any]] = [
        {
            'key': 'alarm_sync',
            'shortcutName': cfg.ios_shortcut_name,
            'titleVi': 'Đặt chuông báo thức',
            'actionLabelVi': 'Chạy đặt chuông',
            'installLabelVi': 'Tải phím tắt',
            'summaryVi': 'Tự động tạo giờ báo thức trong Đồng hồ điện thoại và xác nhận đồng bộ.',
            'actionParam': 'open-alarms',
            'directLaunchUrl': f'{base_pub}/?action=open-alarms',
            'runShortcutUrl': alarm_test_run_url,
            'installFileUrl': (
                cfg.ios_shortcut_icloud_url.strip()
                if cfg.ios_shortcut_icloud_url.strip()
                else f'{base_pub}/api/v1/shortcuts/file/alarm_sync.shortcut'
            ),
            'webcalUrl': webcal_feed_url,
        },
        {
            'key': 'wake_challenge',
            'shortcutName': 'MindClock_MoCauSang',
            'titleVi': 'Mở câu hỏi sáng',
            'actionLabelVi': 'Mở câu sáng',
            'installLabelVi': 'Tải phím tắt',
            'summaryVi': 'Tắt chuông là mở thẳng câu hỏi khởi động buổi sáng để cộng chuỗi.',
            'actionParam': 'start-challenge',
            'directLaunchUrl': f'{base_pub}/?action=start-challenge&alarmId=morning_default',
            'runShortcutUrl': 'shortcuts://run-shortcut?name=MindClock_MoCauSang',
            'installFileUrl': f'{base_pub}/api/v1/shortcuts/file/wake_challenge.shortcut',
            'webcalUrl': '',
        },
        {
            'key': 'focus_desk',
            'shortcutName': 'MindClock_BanDotGio',
            'titleVi': 'Vào bàn đốt giờ',
            'actionLabelVi': 'Vào đốt giờ',
            'installLabelVi': 'Tải phím tắt',
            'summaryVi': 'Mở thẳng bàn hẹn giờ tập trung theo chuyên đề để tích phút học thật.',
            'actionParam': 'start-focus',
            'directLaunchUrl': f'{base_pub}/?action=start-focus',
            'runShortcutUrl': 'shortcuts://run-shortcut?name=MindClock_BanDotGio',
            'installFileUrl': f'{base_pub}/api/v1/shortcuts/file/focus_desk.shortcut',
            'webcalUrl': '',
        },
        {
            'key': 'exam_room',
            'shortcutName': 'MindClock_PhongThi',
            'titleVi': 'Vào phòng thi chuẩn',
            'actionLabelVi': 'Vào phòng thi',
            'installLabelVi': 'Tải phím tắt',
            'summaryVi': 'Mở thẳng phòng luyện đề 3 phần bấm giờ tự động chống khoanh vội.',
            'actionParam': 'start-exam',
            'directLaunchUrl': f'{base_pub}/?action=start-exam',
            'runShortcutUrl': 'shortcuts://run-shortcut?name=MindClock_PhongThi',
            'installFileUrl': f'{base_pub}/api/v1/shortcuts/file/exam_room.shortcut',
            'webcalUrl': '',
        },
        {
            'key': 'streak_group',
            'shortcutName': 'MindClock_NhomChuoi',
            'titleVi': 'Mở nhóm giữ chuỗi',
            'actionLabelVi': 'Mở nhóm học',
            'installLabelVi': 'Tải phím tắt',
            'summaryVi': 'Mở thẳng nhóm học chung để nhận kèo hẹn giờ và cứu bồ lỗi sai.',
            'actionParam': 'open-group',
            'directLaunchUrl': f'{base_pub}/?action=open-group',
            'runShortcutUrl': 'shortcuts://run-shortcut?name=MindClock_NhomChuoi',
            'installFileUrl': f'{base_pub}/api/v1/shortcuts/file/streak_group.shortcut',
            'webcalUrl': '',
        },
    ]

    return {
        'webcalFeedUrl': webcal_feed_url,
        'httpsFeedUrl': https_feed_url,
        'shortcuts': items,
    }


def generate_apple_shortcut_plist_bytes(
    *,
    shortcut_key: str,
    cfg: IosWebApiSettings,
    public_base_url: str,
) -> tuple[bytes, str]:
    base_pub = (public_base_url or cfg.ios_web_public_url).rstrip('/')
    key = (shortcut_key or '').strip().lower()

    target_map: dict[str, tuple[str, str]] = {
        'wake_challenge': (
            'MindClock_MoCauSang',
            f'{base_pub}/?action=start-challenge&alarmId=morning_default',
        ),
        'focus_desk': ('MindClock_BanDotGio', f'{base_pub}/?action=start-focus'),
        'exam_room': ('MindClock_PhongThi', f'{base_pub}/?action=start-exam'),
        'streak_group': ('MindClock_NhomChuoi', f'{base_pub}/?action=open-group'),
    }

    if key == 'alarm_sync':
        filename = f'{cfg.ios_shortcut_name}.shortcut'
        actions: list[dict[str, Any]] = [
            {
                'WFWorkflowActionIdentifier': 'is.workflow.actions.text.split',
                'WFWorkflowActionParameters': {
                    'WFTextSeparator': 'Custom',
                    'WFTextCustomSeparator': '|',
                },
            },
            {
                'WFWorkflowActionIdentifier': 'is.workflow.actions.getitemfromlist',
                'WFWorkflowActionParameters': {
                    'WFItemSpecifier': 'Item At Index',
                    'WFItemIndex': 1,
                },
            },
            {
                'WFWorkflowActionIdentifier': 'is.workflow.actions.alarm.create',
                'WFWorkflowActionParameters': {
                    'WFLabel': 'Báo thức học MindClock',
                },
            },
            {
                'WFWorkflowActionIdentifier': 'is.workflow.actions.openurl',
                'WFWorkflowActionParameters': {
                    'WFInput': f'{base_pub}/?shortcutConfirmed=1&alarmId=test_ping',
                },
            },
        ]
    elif key in target_map:
        sc_name, target_url = target_map[key]
        filename = f'{sc_name}.shortcut'
        actions = [
            {
                'WFWorkflowActionIdentifier': 'is.workflow.actions.openurl',
                'WFWorkflowActionParameters': {
                    'WFInput': target_url,
                },
            }
        ]
    else:
        raise AppError(404, 'SHORTCUT_NOT_FOUND', 'Không tìm thấy mẫu phím tắt này.')

    workflow_dict: dict[str, Any] = {
        'WFWorkflowClientVersion': '2302.0.4',
        'WFWorkflowClientRelease': '17.0',
        'WFWorkflowMinimumClientVersion': 900,
        'WFWorkflowMinimumClientVersionString': '900',
        'WFWorkflowIcon': {
            'WFWorkflowIconStartColor': 309419775,
            'WFWorkflowIconGlyphNumber': 59722,
        },
        'WFWorkflowImportQuestions': [],
        'WFWorkflowTypes': ['NCWidget', 'WatchKit'],
        'WFWorkflowInputContentItemClasses': ['WFStringContentItem'],
        'WFWorkflowActions': actions,
    }
    return plistlib.dumps(workflow_dict, fmt=plistlib.FMT_BINARY), filename


def _escape_ics(raw: str) -> str:
    return (
        (raw or '')
        .replace('\\', '\\\\')
        .replace(';', '\\;')
        .replace(',', '\\,')
        .replace('\n', ' ')
        .strip()
    )


def _rrule_for_weekdays(weekdays: list[int] | None) -> str:
    valid = sorted({int(d) for d in (weekdays or []) if int(d) in _ISO_WEEKDAY_TO_BYDAY})
    if not valid or len(valid) == 7:
        return 'RRULE:FREQ=DAILY'
    byday = ','.join(_ISO_WEEKDAY_TO_BYDAY[d] for d in valid)
    return f'RRULE:FREQ=WEEKLY;BYDAY={byday}'


_VTIMEZONE_HO_CHI_MINH: list[str] = [
    'BEGIN:VTIMEZONE',
    'TZID:Asia/Ho_Chi_Minh',
    'X-LIC-LOCATION:Asia/Ho_Chi_Minh',
    'BEGIN:STANDARD',
    'TZOFFSETFROM:+0700',
    'TZOFFSETTO:+0700',
    'TZNAME:+07',
    'DTSTART:19700101T000000',
    'END:STANDARD',
    'END:VTIMEZONE',
]


def generate_guest_alarms_ics_feed(
    *,
    public_base_url: str,
    today_ymd: str,
    raw_alarms: str = '',
) -> str:
    """Sinh tệp lịch .ics hợp lệ cho cả khách chưa đăng nhập hoặc truyền danh sách chuông trên máy."""
    base_pub = public_base_url.rstrip('/')
    now_stamp = datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%SZ')
    ymd_compact = (today_ymd or datetime.now(timezone.utc).strftime('%Y%m%d')).replace('-', '')

    lines: list[str] = [
        'BEGIN:VCALENDAR',
        'VERSION:2.0',
        'PRODID:-//MindClock//All Shortcuts & Alarms//VI',
        'CALSCALE:GREGORIAN',
        'METHOD:PUBLISH',
        'X-WR-CALNAME:Chuông học MindClock',
        'X-WR-TIMEZONE:Asia/Ho_Chi_Minh',
        *_VTIMEZONE_HO_CHI_MINH,
    ]

    parsed_entries: list[tuple[str, str, list[int], str]] = []
    if raw_alarms.strip():
        for idx, chunk in enumerate(raw_alarms.split(';')[:12]):
            seg = [p.strip() for p in chunk.split('|')]
            if not seg or not seg[0]:
                continue
            hhmm = seg[0]
            lbl = seg[1] if len(seg) >= 2 and seg[1] else 'Báo thức học MindClock'
            days_raw = seg[2] if len(seg) >= 3 else '1,2,3,4,5,6,7'
            days = [int(x) for x in days_raw.split(',') if x.strip().isdigit()]
            aid = seg[3] if len(seg) >= 4 and seg[3] else f'local_{idx + 1}'
            parsed_entries.append((hhmm, lbl, days, aid))

    if not parsed_entries:
        parsed_entries = [
            ('06:00', 'Báo thức học sáng MindClock', [1, 2, 3, 4, 5, 6, 7], 'morning_default'),
            ('20:00', 'Giờ vào bàn tập trung MindClock', [1, 2, 3, 4, 5, 6, 7], 'evening_focus'),
        ]

    for idx, (hhmm, lbl, wds, aid) in enumerate(parsed_entries):
        parts_t = hhmm.split(':')
        hh = (parts_t[0] if len(parts_t) > 0 else '06').zfill(2)[:2]
        mm = (parts_t[1] if len(parts_t) > 1 else '00').zfill(2)[:2]
        action_q = 'start-focus' if aid == 'evening_focus' else f'start-challenge&alarmId={aid}'
        wake_url = f'{base_pub}/?action={action_q}'
        lines.extend(
            [
                'BEGIN:VEVENT',
                f'UID:mindclock-local-{aid}-{idx}@mindclock.online',
                f'DTSTAMP:{now_stamp}',
                f'DTSTART;TZID=Asia/Ho_Chi_Minh:{ymd_compact}T{hh}{mm}00',
                'DURATION:PT15M',
                _rrule_for_weekdays(wds),
                f'SUMMARY:{_escape_ics(lbl)}',
                f'DESCRIPTION:Chạm mở MindClock: {wake_url}',
                f'URL:{wake_url}',
                'BEGIN:VALARM',
                'TRIGGER:-PT0M',
                'ACTION:AUDIO',
                'END:VALARM',
                'BEGIN:VALARM',
                'TRIGGER:-PT0M',
                'ACTION:DISPLAY',
                f'DESCRIPTION:{_escape_ics(lbl)}',
                'END:VALARM',
                'END:VEVENT',
            ]
        )

    lines.append('END:VCALENDAR')
    return '\r\n'.join(lines) + '\r\n'


def generate_user_alarms_ics_feed(
    *,
    db: Session,
    user: User,
    public_base_url: str,
    today_ymd: str,
) -> str:
    base_pub = public_base_url.rstrip('/')
    now_stamp = datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%SZ')
    ymd_compact = (today_ymd or '20261210').replace('-', '')
    clean_alias = _escape_ics(getattr(user, 'alias', None) or 'Học sinh')

    lines: list[str] = [
        'BEGIN:VCALENDAR',
        'VERSION:2.0',
        'PRODID:-//MindClock//All Shortcuts & Alarms//VI',
        'CALSCALE:GREGORIAN',
        'METHOD:PUBLISH',
        f'X-WR-CALNAME:Chuông học MindClock ({clean_alias})',
        'X-WR-TIMEZONE:Asia/Ho_Chi_Minh',
        *_VTIMEZONE_HO_CHI_MINH,
    ]

    alarms = list(
        db.scalars(
            select(Alarm).where(
                Alarm.user_id == user.id,
                Alarm.enabled.is_(True),
            )
        )
    )
    ios_states = {
        st.alarm_id: st
        for st in db.scalars(
            select(IosAlarmSyncState).where(IosAlarmSyncState.user_id == user.id)
        )
    }

    for alarm in alarms:
        parts_t = (alarm.local_time or '06:00').split(':')
        hh = (parts_t[0] if len(parts_t) > 0 else '06').zfill(2)
        mm = (parts_t[1] if len(parts_t) > 1 else '00').zfill(2)
        st = ios_states.get(alarm.id)
        label = 'Báo thức học sáng'
        if st and st.last_shortcut_payload:
            seg = st.last_shortcut_payload.split('|')
            if len(seg) >= 2 and seg[1].strip():
                label = seg[1].strip()
        wake_url = f'{base_pub}/?action=start-challenge&alarmId={alarm.id}'
        wds = alarm.weekdays_json if isinstance(alarm.weekdays_json, list) else []
        lines.extend(
            [
                'BEGIN:VEVENT',
                f'UID:mindclock-alarm-{alarm.id}@mindclock.online',
                f'DTSTAMP:{now_stamp}',
                f'DTSTART;TZID=Asia/Ho_Chi_Minh:{ymd_compact}T{hh}{mm}00',
                'DURATION:PT15M',
                _rrule_for_weekdays(wds),
                f'SUMMARY:{_escape_ics(label)}',
                f'DESCRIPTION:Chạm mở câu hỏi MindClock: {wake_url}',
                f'URL:{wake_url}',
                'BEGIN:VALARM',
                'TRIGGER:-PT0M',
                'ACTION:AUDIO',
                'END:VALARM',
                'BEGIN:VALARM',
                'TRIGGER:-PT0M',
                'ACTION:DISPLAY',
                f'DESCRIPTION:{_escape_ics(label)}',
                'END:VALARM',
                'END:VEVENT',
            ]
        )

    accepted_sched_rows = db.execute(
        select(GroupStudySchedule, CommitmentGroup)
        .join(
            GroupStudyScheduleMember,
            GroupStudyScheduleMember.schedule_id == GroupStudySchedule.id,
        )
        .join(CommitmentGroup, CommitmentGroup.id == GroupStudySchedule.group_id)
        .where(
            GroupStudyScheduleMember.user_id == user.id,
            GroupStudyScheduleMember.decision == 'accepted',
            GroupStudySchedule.status == 'active',
        )
    ).all()

    for sched, grp in accepted_sched_rows:
        parts_t = (sched.local_time or '20:00').split(':')
        hh = (parts_t[0] if len(parts_t) > 0 else '20').zfill(2)
        mm = (parts_t[1] if len(parts_t) > 1 else '00').zfill(2)
        subj_vi = subject_label_vi(sched.subject_code)
        summary = f'Hẹn học nhóm {grp.name} · Môn {subj_vi}'
        group_url = f'{base_pub}/?action=open-group'
        wds = sched.weekdays_json if isinstance(sched.weekdays_json, list) else []
        lines.extend(
            [
                'BEGIN:VEVENT',
                f'UID:mindclock-group-sched-{sched.id}@mindclock.online',
                f'DTSTAMP:{now_stamp}',
                f'DTSTART;TZID=Asia/Ho_Chi_Minh:{ymd_compact}T{hh}{mm}00',
                'DURATION:PT25M',
                _rrule_for_weekdays(wds),
                f'SUMMARY:{_escape_ics(summary)}',
                f'DESCRIPTION:Chạm vào nhóm giữ chuỗi MindClock: {group_url}',
                f'URL:{group_url}',
                'BEGIN:VALARM',
                'TRIGGER:-PT0M',
                'ACTION:DISPLAY',
                f'DESCRIPTION:{_escape_ics(summary)}',
                'END:VALARM',
                'END:VEVENT',
            ]
        )

    if not alarms and not accepted_sched_rows:
        wake_url = f'{base_pub}/?action=start-challenge&alarmId=morning_default'
        lines.extend(
            [
                'BEGIN:VEVENT',
                f'UID:mindclock-default-morning-{user.id}@mindclock.online',
                f'DTSTAMP:{now_stamp}',
                f'DTSTART;TZID=Asia/Ho_Chi_Minh:{ymd_compact}T060000',
                'DURATION:PT15M',
                'RRULE:FREQ=DAILY',
                'SUMMARY:Báo thức học sáng MindClock',
                f'DESCRIPTION:Chạm mở câu hỏi sáng MindClock: {wake_url}',
                f'URL:{wake_url}',
                'BEGIN:VALARM',
                'TRIGGER:-PT0M',
                'ACTION:AUDIO',
                'END:VALARM',
                'BEGIN:VALARM',
                'TRIGGER:-PT0M',
                'ACTION:DISPLAY',
                'DESCRIPTION:Báo thức học sáng MindClock',
                'END:VALARM',
                'END:VEVENT',
            ]
        )

    lines.append('END:VCALENDAR')
    return '\r\n'.join(lines) + '\r\n'
