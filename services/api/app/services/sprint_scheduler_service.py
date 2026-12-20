"""Dich vu rai lich Chang hoc nhom 70/30 va dong bo bao thuc theo Ma tran (T189).

Bat bien:
- Moi thanh vien phai cung to hop co mon `sprint.subject_code` (tach ro CONG_NGHE_CN/NN).
- 70% ca dau uu tien o trong so cao / con hong; 30% ca cuoi tron tong hop dung ty le.
- Phat hien trung gio bao thuc (+/-15p) truoc khi lap lich moi.
- Xin doi ca chung truoc gio hen >= 30p, toi da 2 lan/tuan.
- Khong thuong chuoi cho khung gio sau 23:30 (`Asia/Ho_Chi_Minh`).
- Archive Ma tran cu tu dong go/tat lien ket bao thuc nhom cu.
"""

from __future__ import annotations

from datetime import date, datetime, time, timedelta, timezone
import re
from typing import Any
from zoneinfo import ZoneInfo

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.db.models import (
    Alarm,
    CommitmentGroup,
    CommitmentGroupMember,
    ExamMatrix,
    ExamMatrixCell,
    GroupAlarmEnrollment,
    StudySprint,
    StudySprintDay,
    User,
)
from app.services.eduskills_adapter import normalize_subject_code

VN_TZ = ZoneInfo('Asia/Ho_Chi_Minh')
_HHMM_RE = re.compile(r'^([01]?\d|2[0-3]):([0-5]\d)$')
MAX_RESCHEDULES_PER_WEEK = 2
MIN_RESCHEDULE_LEAD_MINUTES = 30
CONFLICT_WINDOW_MINUTES = 15
NO_STREAK_CUTOFF_MINUTES = 23 * 60 + 30  # 23:30


class SprintError(Exception):
    def __init__(
        self,
        *,
        status_code: int,
        code: str,
        message_vi: str,
        details: dict[str, Any] | None = None,
    ) -> None:
        super().__init__(message_vi)
        self.status_code = status_code
        self.code = code
        self.message_vi = message_vi
        self.details = details or {}


def _now_utc() -> datetime:
    return datetime.now(timezone.utc)


def _normalize_hhmm(raw: str) -> str:
    m = _HHMM_RE.match((raw or '').strip())
    if not m:
        raise SprintError(
            status_code=422,
            code='INVALID_TIME_FORMAT',
            message_vi='Giờ hẹn chưa đúng định dạng (ví dụ 19:30).',
        )
    return f'{int(m.group(1)):02d}:{int(m.group(2)):02d}'


def _hhmm_to_minutes(hhmm: str) -> int:
    h_s, m_s = _normalize_hhmm(hhmm).split(':')
    return int(h_s) * 60 + int(m_s)


def _parse_iso_date(raw: str | None, fallback: date) -> date:
    if not raw:
        return fallback
    try:
        return date.fromisoformat(raw.strip()[:10])
    except ValueError as exc:
        raise SprintError(
            status_code=422,
            code='INVALID_DATE_FORMAT',
            message_vi='Ngày chưa đúng định dạng YYYY-MM-DD.',
        ) from exc


def is_streak_eligible_time(alarm_time: str) -> bool:
    """Không thưởng chuỗi sau 23h30 để bảo vệ giấc ngủ học sinh."""
    return _hhmm_to_minutes(alarm_time) <= NO_STREAK_CUTOFF_MINUTES


def _cell_priority_key(cell: ExamMatrixCell) -> tuple[float, float, int]:
    att = int(cell.attempts_count or 0)
    cor = int(cell.correct_count or 0)
    # Ưu tiên ô chưa làm hoặc độ chính xác thấp trước, rồi mới tới trọng số cao.
    acc = (cor / float(att)) if att > 0 else 0.0
    return (acc, -float(cell.weight_points or 1.0), int(cell.order_index or 0))


def allocate_sprint_days(
    cells: list[ExamMatrixCell],
    total_days: int,
) -> list[dict[str, Any]]:
    """Phân bổ 70% ca đầu vào ô trọng số cao/còn hổng, 30% ca cuối trộn tổng hợp."""
    days = max(1, min(14, int(total_days)))
    if not cells:
        return [
            {
                'dayIndex': i + 1,
                'phase': 'focus' if i < max(1, round(days * 0.7)) else 'review_mix',
                'cellId': None,
                'topicTitleVi': 'Tổng hợp theo ma trận',
            }
            for i in range(days)
        ]

    focus_count = days if days == 1 else max(1, min(days - 1, round(days * 0.7)))
    prioritized = sorted(cells, key=_cell_priority_key)
    weighted_mix = sorted(cells, key=lambda c: (-float(c.weight_points or 1.0), c.order_index))

    plan: list[dict[str, Any]] = []
    for i in range(days):
        if i < focus_count:
            chosen = prioritized[i % len(prioritized)]
            plan.append(
                {
                    'dayIndex': i + 1,
                    'phase': 'focus',
                    'cellId': chosen.id,
                    'topicTitleVi': chosen.topic_title_vi,
                }
            )
        else:
            mix_idx = (i - focus_count) % len(weighted_mix)
            chosen = weighted_mix[mix_idx]
            plan.append(
                {
                    'dayIndex': i + 1,
                    'phase': 'review_mix',
                    'cellId': chosen.id,
                    'topicTitleVi': f'Tổng hợp: {chosen.topic_title_vi}',
                }
            )
    return plan


def _user_has_subject(user: User, subject_code: str) -> bool:
    target = normalize_subject_code(subject_code)
    selected = [
        normalize_subject_code(str(item))
        for item in (user.selected_subjects_json or [])
        if str(item).strip()
    ]
    if not selected:
        return True
    return target in selected


def _require_active_member(db: Session, *, group_id: str, user_id: str) -> CommitmentGroupMember:
    member = db.scalar(
        select(CommitmentGroupMember).where(
            CommitmentGroupMember.group_id == group_id,
            CommitmentGroupMember.user_id == user_id,
            CommitmentGroupMember.status == 'active',
        )
    )
    if member is None:
        raise SprintError(
            status_code=403,
            code='FORBIDDEN_GROUP_MEMBER',
            message_vi='Bạn chưa thuộc nhóm học tập này.',
        )
    return member


def serialize_sprint(
    sprint: StudySprint,
    days: list[StudySprintDay],
    enrollments: list[GroupAlarmEnrollment] | None = None,
) -> dict[str, Any]:
    streak_ok = is_streak_eligible_time(sprint.alarm_time)
    out: dict[str, Any] = {
        'id': sprint.id,
        'groupId': sprint.group_id,
        'matrixId': sprint.matrix_id,
        'trackKey': sprint.track_key,
        'subjectCode': sprint.subject_code,
        'titleVi': sprint.title_vi,
        'startDate': sprint.start_date,
        'examDate': sprint.exam_date,
        'alarmTime': sprint.alarm_time,
        'timeZone': sprint.time_zone,
        'durationMinutes': int(sprint.duration_minutes or 45),
        'rescheduleCountWeek': int(sprint.reschedule_count_week or 0),
        'reschedulesRemainingWeek': max(
            0, MAX_RESCHEDULES_PER_WEEK - int(sprint.reschedule_count_week or 0)
        ),
        'streakEligible': streak_ok,
        'lateNightNoticeVi': (
            '' if streak_ok else 'Khung giờ sau 23h30 không tính thưởng chuỗi để bảo vệ giấc ngủ.'
        ),
        'status': sprint.status,
        'days': [
            {
                'id': d.id,
                'dayIndex': d.day_index,
                'localDate': d.local_date,
                'phase': d.phase,
                'cellId': d.cell_id,
                'topicTitleVi': d.topic_title_vi,
                'subjectCode': d.subject_code,
                'alarmTime': d.alarm_time,
                'rescheduledFromTime': d.rescheduled_from_time,
                'status': d.status,
            }
            for d in sorted(days, key=lambda item: item.day_index)
        ],
    }
    if enrollments is not None:
        active = [e for e in enrollments if e.status == 'active']
        total_active = len(active)
        today_vn_iso = _now_utc().astimezone(VN_TZ).date().isoformat()
        today_day = next((d for d in days if d.local_date == today_vn_iso), None)
        if today_day is not None:
            done_today_count = sum(
                1 for e in active if today_day.day_index in (e.completed_days_json or [])
            )
        else:
            done_today_count = sum(1 for e in active if e.completed_days_json)
        ratio = (done_today_count / float(total_active)) if total_active > 0 else 0.0
        out['enrollmentSummary'] = {
            'enrolledCount': total_active,
            'activeCompletedCount': done_today_count,
            'completionRatio': round(ratio, 2),
            'targetRatio': 0.6,
            'groupTargetMet': total_active > 0 and ratio >= 0.6,
        }
        out['enrollments'] = [
            {
                'userId': e.user_id,
                'alarmTime': e.alarm_time,
                'status': e.status,
                'localAlarmId': e.local_alarm_id,
                'completedDays': list(e.completed_days_json or []),
            }
            for e in enrollments
        ]
    return out


def create_group_sprint(
    db: Session,
    *,
    user_id: str,
    group_id: str,
    matrix_id: str,
    alarm_time: str,
    start_date: str | None = None,
    exam_date: str | None = None,
    days_count: int | None = None,
    duration_minutes: int = 45,
    title_vi: str = '',
) -> tuple[StudySprint, list[StudySprintDay]]:
    group = db.scalar(select(CommitmentGroup).where(CommitmentGroup.id == group_id))
    if group is None:
        raise SprintError(status_code=404, code='GROUP_NOT_FOUND', message_vi='Không tìm thấy nhóm.')
    _require_active_member(db, group_id=group_id, user_id=user_id)

    matrix = db.scalar(select(ExamMatrix).where(ExamMatrix.id == matrix_id))
    if matrix is None:
        raise SprintError(status_code=404, code='MATRIX_NOT_FOUND', message_vi='Không tìm thấy ma trận.')
    if matrix.status != 'active':
        raise SprintError(
            status_code=400,
            code='MATRIX_NOT_CONFIRMED',
            message_vi='Cần xác nhận ma trận trước khi rải lịch cho nhóm.',
        )
    if matrix.scope == 'personal' and matrix.owner_user_id != user_id:
        raise SprintError(status_code=403, code='FORBIDDEN_OWNER', message_vi='Không dùng được ma trận riêng của người khác.')

    cells = list(
        db.scalars(
            select(ExamMatrixCell)
            .where(ExamMatrixCell.matrix_id == matrix_id, ExamMatrixCell.user_confirmed.is_(True))
            .order_by(ExamMatrixCell.order_index)
        )
    )
    if not cells:
        raise SprintError(
            status_code=400,
            code='MATRIX_NO_CONFIRMED_CELLS',
            message_vi='Ma trận chưa có chủ đề nào được xác nhận.',
        )

    clean_time = _normalize_hhmm(alarm_time)
    today_vn = _now_utc().astimezone(VN_TZ).date()
    start_d = _parse_iso_date(start_date, today_vn)
    if days_count is not None:
        total_days = max(1, min(14, int(days_count)))
        end_d = start_d + timedelta(days=total_days - 1)
    elif exam_date or matrix.exam_date:
        end_d = _parse_iso_date(exam_date or matrix.exam_date, start_d + timedelta(days=5))
        span = (end_d - start_d).days + 1
        total_days = max(1, min(14, span))
        end_d = start_d + timedelta(days=total_days - 1)
    else:
        total_days = 6
        end_d = start_d + timedelta(days=5)

    week_iso = start_d.isocalendar()
    sprint = StudySprint(
        group_id=group.id,
        matrix_id=matrix.id,
        created_by_user_id=user_id,
        track_key=matrix.track_key,
        subject_code=matrix.subject_code,
        title_vi=(title_vi.strip() or f'Chặng {matrix.title_vi}')[:200],
        start_date=start_d.isoformat(),
        exam_date=end_d.isoformat(),
        alarm_time=clean_time,
        time_zone=group.time_zone or 'Asia/Ho_Chi_Minh',
        duration_minutes=max(15, min(120, int(duration_minutes or 45))),
        reschedule_count_week=0,
        reschedule_week_key=f'{week_iso.year}-W{week_iso.week:02d}',
        status='active',
    )
    db.add(sprint)
    db.flush()

    alloc = allocate_sprint_days(cells, total_days)
    day_rows: list[StudySprintDay] = []
    for slot in alloc:
        local_d = start_d + timedelta(days=slot['dayIndex'] - 1)
        row = StudySprintDay(
            sprint_id=sprint.id,
            day_index=slot['dayIndex'],
            local_date=local_d.isoformat(),
            phase=slot['phase'],
            cell_id=slot['cellId'],
            topic_title_vi=slot['topicTitleVi'],
            subject_code=matrix.subject_code,
            alarm_time=clean_time,
            status='scheduled',
        )
        day_rows.append(row)
        db.add(row)

    db.commit()
    db.refresh(sprint)
    return sprint, day_rows


def _find_conflicting_alarm(
    db: Session,
    *,
    user_id: str,
    target_time: str,
    exclude_alarm_id: str | None = None,
) -> Alarm | None:
    target_min = _hhmm_to_minutes(target_time)
    alarms = list(
        db.scalars(select(Alarm).where(Alarm.user_id == user_id, Alarm.enabled.is_(True)))
    )
    for al in alarms:
        if exclude_alarm_id and al.id == exclude_alarm_id:
            continue
        try:
            al_min = _hhmm_to_minutes(al.local_time)
        except SprintError:
            continue
        diff = abs(al_min - target_min)
        if min(diff, 1440 - diff) <= CONFLICT_WINDOW_MINUTES:
            return al
    return None


def enroll_member_in_sprint(
    db: Session,
    *,
    user_id: str,
    sprint_id: str,
    override_conflict: bool = False,
) -> dict[str, Any]:
    sprint = db.scalar(select(StudySprint).where(StudySprint.id == sprint_id))
    if sprint is None or sprint.status == 'cancelled':
        raise SprintError(
            status_code=404,
            code='SPRINT_NOT_FOUND',
            message_vi='Chặng học nhóm không còn hoạt động.',
        )
    _require_active_member(db, group_id=sprint.group_id, user_id=user_id)

    user = db.scalar(select(User).where(User.id == user_id))
    if user is None:
        raise SprintError(status_code=404, code='USER_NOT_FOUND', message_vi='Không tìm thấy tài khoản.')
    if not _user_has_subject(user, sprint.subject_code):
        raise SprintError(
            status_code=403,
            code='TRACK_MISMATCH',
            message_vi='Tổ hợp môn của bạn chưa khớp với Chặng học nhóm này.',
            details={'subjectCode': sprint.subject_code},
        )

    existing = db.scalar(
        select(GroupAlarmEnrollment).where(
            GroupAlarmEnrollment.sprint_id == sprint.id,
            GroupAlarmEnrollment.user_id == user_id,
        )
    )
    conflict = _find_conflicting_alarm(
        db,
        user_id=user_id,
        target_time=sprint.alarm_time,
        exclude_alarm_id=existing.local_alarm_id if existing else None,
    )
    if conflict is not None and not override_conflict:
        raise SprintError(
            status_code=409,
            code='ALARM_CONFLICT',
            message_vi=f'Bạn đã có báo thức lúc {conflict.local_time} gần giờ hẹn nhóm {sprint.alarm_time}.',
            details={
                'conflictAlarmId': conflict.id,
                'conflictTime': conflict.local_time,
                'groupAlarmTime': sprint.alarm_time,
            },
        )

    days = list(
        db.scalars(
            select(StudySprintDay)
            .where(StudySprintDay.sprint_id == sprint.id)
            .order_by(StudySprintDay.day_index)
        )
    )
    weekdays = sorted({date.fromisoformat(d.local_date).isoweekday() for d in days if d.status != 'cancelled'})
    if existing and existing.local_alarm_id:
        alarm = db.scalar(select(Alarm).where(Alarm.id == existing.local_alarm_id))
    else:
        alarm = None

    if alarm is None:
        alarm = Alarm(
            user_id=user_id,
            local_time=sprint.alarm_time,
            time_zone=sprint.time_zone,
            weekdays_json=weekdays,
            enabled=True,
            challenge_mode='strict',
            snooze_minutes=None,
            revision=1,
        )
        db.add(alarm)
        db.flush()
    else:
        alarm.local_time = sprint.alarm_time
        alarm.time_zone = sprint.time_zone
        alarm.weekdays_json = weekdays
        alarm.enabled = True
        alarm.revision = int(alarm.revision or 1) + 1

    if existing is None:
        existing = GroupAlarmEnrollment(
            sprint_id=sprint.id,
            user_id=user_id,
            matrix_id=sprint.matrix_id,
            local_alarm_id=alarm.id,
            alarm_time=sprint.alarm_time,
            time_zone=sprint.time_zone,
            status='active',
            completed_days_json=[],
        )
        db.add(existing)
    else:
        existing.local_alarm_id = alarm.id
        existing.alarm_time = sprint.alarm_time
        existing.status = 'active'
        existing.updated_at = _now_utc()

    db.commit()
    return {
        'enrollmentId': existing.id,
        'sprintId': sprint.id,
        'matrixId': sprint.matrix_id,
        'subjectCode': sprint.subject_code,
        'alarmId': alarm.id,
        'alarmTime': sprint.alarm_time,
        'streakEligible': is_streak_eligible_time(sprint.alarm_time),
        'shortcutPayload': f'{sprint.alarm_time}|{sprint.subject_code}|{sprint.matrix_id}',
        'days': [
            {
                'dayIndex': d.day_index,
                'localDate': d.local_date,
                'alarmTime': d.alarm_time,
                'subjectCode': d.subject_code,
                'matrixId': sprint.matrix_id,
                'cellId': d.cell_id,
                'topicTitleVi': d.topic_title_vi,
                'phase': d.phase,
            }
            for d in days
        ],
    }


def reschedule_sprint_day(
    db: Session,
    *,
    user_id: str,
    sprint_id: str,
    day_index: int,
    new_alarm_time: str,
    now_utc: datetime | None = None,
) -> tuple[StudySprint, list[StudySprintDay]]:
    sprint = db.scalar(select(StudySprint).where(StudySprint.id == sprint_id))
    if sprint is None or sprint.status == 'cancelled':
        raise SprintError(status_code=404, code='SPRINT_NOT_FOUND', message_vi='Không tìm thấy Chặng học nhóm.')
    _require_active_member(db, group_id=sprint.group_id, user_id=user_id)

    day_row = db.scalar(
        select(StudySprintDay).where(
            StudySprintDay.sprint_id == sprint.id,
            StudySprintDay.day_index == day_index,
        )
    )
    if day_row is None:
        raise SprintError(status_code=404, code='SPRINT_DAY_NOT_FOUND', message_vi='Không tìm thấy ngày học này.')

    ref_now = (now_utc or _now_utc()).astimezone(VN_TZ)
    week_iso = ref_now.date().isocalendar()
    week_key = f'{week_iso.year}-W{week_iso.week:02d}'
    if sprint.reschedule_week_key != week_key:
        sprint.reschedule_week_key = week_key
        sprint.reschedule_count_week = 0

    if int(sprint.reschedule_count_week or 0) >= MAX_RESCHEDULES_PER_WEEK:
        raise SprintError(
            status_code=429,
            code='RESCHEDULE_LIMIT_REACHED',
            message_vi='Nhóm đã dùng hết 2 lần xin dời ca trong tuần này.',
        )

    clean_new_time = _normalize_hhmm(new_alarm_time)
    sched_date = date.fromisoformat(day_row.local_date)
    h_s, m_s = day_row.alarm_time.split(':')
    sched_dt = datetime.combine(sched_date, time(int(h_s), int(m_s)), tzinfo=VN_TZ)
    if (sched_dt - ref_now).total_seconds() < MIN_RESCHEDULE_LEAD_MINUTES * 60:
        raise SprintError(
            status_code=400,
            code='TOO_LATE_TO_RESCHEDULE',
            message_vi='Chỉ được xin dời ca trước giờ hẹn ít nhất 30 phút.',
        )

    day_row.rescheduled_from_time = day_row.alarm_time
    day_row.alarm_time = clean_new_time
    sprint.reschedule_count_week = int(sprint.reschedule_count_week or 0) + 1
    sprint.status = 'rescheduled'
    sprint.updated_at = _now_utc()

    if day_index == 1:
        sprint.alarm_time = clean_new_time
        enrolls = list(
            db.scalars(
                select(GroupAlarmEnrollment).where(
                    GroupAlarmEnrollment.sprint_id == sprint.id,
                    GroupAlarmEnrollment.status == 'active',
                )
            )
        )
        for en in enrolls:
            en.alarm_time = clean_new_time
            if en.local_alarm_id:
                al = db.scalar(select(Alarm).where(Alarm.id == en.local_alarm_id))
                if al is not None:
                    al.local_time = clean_new_time
                    al.revision = int(al.revision or 1) + 1

    db.commit()
    days = list(
        db.scalars(
            select(StudySprintDay)
            .where(StudySprintDay.sprint_id == sprint.id)
            .order_by(StudySprintDay.day_index)
        )
    )
    return sprint, days


def get_sprint_board(db: Session, *, user_id: str, sprint_id: str) -> dict[str, Any]:
    sprint = db.scalar(select(StudySprint).where(StudySprint.id == sprint_id))
    if sprint is None:
        raise SprintError(status_code=404, code='SPRINT_NOT_FOUND', message_vi='Không tìm thấy Chặng học nhóm.')
    _require_active_member(db, group_id=sprint.group_id, user_id=user_id)
    days = list(
        db.scalars(
            select(StudySprintDay)
            .where(StudySprintDay.sprint_id == sprint.id)
            .order_by(StudySprintDay.day_index)
        )
    )
    enrollments = list(
        db.scalars(
            select(GroupAlarmEnrollment).where(GroupAlarmEnrollment.sprint_id == sprint.id)
        )
    )
    return serialize_sprint(sprint, days, enrollments)


def leave_sprint_enrollment(db: Session, *, user_id: str, sprint_id: str) -> dict[str, Any]:
    enrollment = db.scalar(
        select(GroupAlarmEnrollment).where(
            GroupAlarmEnrollment.sprint_id == sprint_id,
            GroupAlarmEnrollment.user_id == user_id,
        )
    )
    if enrollment is None:
        return {'sprintId': sprint_id, 'status': 'not_enrolled'}
    enrollment.status = 'left_group'
    enrollment.updated_at = _now_utc()
    if enrollment.local_alarm_id:
        al = db.scalar(select(Alarm).where(Alarm.id == enrollment.local_alarm_id))
        if al is not None:
            al.enabled = False
            al.revision = int(al.revision or 1) + 1
    db.commit()
    return {'sprintId': sprint_id, 'status': 'left_group', 'disabledAlarmId': enrollment.local_alarm_id}


def detach_sprints_for_matrix(db: Session, *, matrix_id: str) -> int:
    """Tự động gỡ & tắt chuông liên kết khi Ma trận bị archive/clean (`T189` AC-4)."""
    sprints = list(
        db.scalars(select(StudySprint).where(StudySprint.matrix_id == matrix_id))
    )
    disabled_alarms = 0
    for sp in sprints:
        if sp.status != 'cancelled':
            sp.status = 'cancelled'
            sp.updated_at = _now_utc()
        for day in db.scalars(
            select(StudySprintDay).where(
                StudySprintDay.sprint_id == sp.id, StudySprintDay.status != 'done'
            )
        ):
            day.status = 'cancelled'
    enrollments = list(
        db.scalars(
            select(GroupAlarmEnrollment).where(
                GroupAlarmEnrollment.matrix_id == matrix_id,
                GroupAlarmEnrollment.status == 'active',
            )
        )
    )
    for en in enrollments:
        en.status = 'detached'
        en.updated_at = _now_utc()
        if en.local_alarm_id:
            al = db.scalar(select(Alarm).where(Alarm.id == en.local_alarm_id))
            if al is not None and al.enabled:
                al.enabled = False
                al.revision = int(al.revision or 1) + 1
                disabled_alarms += 1
    return disabled_alarms


def list_group_sprints(db: Session, *, user_id: str, group_id: str) -> list[dict[str, Any]]:
    _require_active_member(db, group_id=group_id, user_id=user_id)
    sprints = list(
        db.scalars(
            select(StudySprint)
            .where(StudySprint.group_id == group_id, StudySprint.status != 'cancelled')
            .order_by(StudySprint.created_at.desc())
            .limit(10)
        )
    )
    out: list[dict[str, Any]] = []
    for sp in sprints:
        days = list(
            db.scalars(
                select(StudySprintDay)
                .where(StudySprintDay.sprint_id == sp.id)
                .order_by(StudySprintDay.day_index)
            )
        )
        enrolls = list(
            db.scalars(select(GroupAlarmEnrollment).where(GroupAlarmEnrollment.sprint_id == sp.id))
        )
        out.append(serialize_sprint(sp, days, enrolls))
    return out


def record_sprint_day_completion(
    db: Session,
    *,
    user_id: str,
    sprint_id: str,
    day_index: int = 1,
    now_utc: datetime | None = None,
) -> dict[str, Any]:
    """Ghi nhận hoàn thành 1 ngày Chặng nhóm; >= 60% thành viên xong thì đánh dấu 'done' & chăm sóc thú nhóm nếu trước 23h30."""
    import math
    from app.db.models import CommitmentPetCare

    sprint = db.scalar(select(StudySprint).where(StudySprint.id == sprint_id))
    if sprint is None or sprint.status == 'cancelled':
        raise SprintError(status_code=404, code='SPRINT_NOT_FOUND', message_vi='Chặng học nhóm không còn hoạt động.')
    _require_active_member(db, group_id=sprint.group_id, user_id=user_id)

    day_row = db.scalar(
        select(StudySprintDay).where(
            StudySprintDay.sprint_id == sprint.id,
            StudySprintDay.day_index == day_index,
        )
    )
    if day_row is None:
        raise SprintError(status_code=404, code='SPRINT_DAY_NOT_FOUND', message_vi='Không tìm thấy ngày học này.')

    ref_now = (now_utc or _now_utc()).astimezone(VN_TZ)
    after_2330 = (ref_now.hour * 60 + ref_now.minute) > NO_STREAK_CUTOFF_MINUTES

    enrollment = db.scalar(
        select(GroupAlarmEnrollment).where(
            GroupAlarmEnrollment.sprint_id == sprint.id,
            GroupAlarmEnrollment.user_id == user_id,
            GroupAlarmEnrollment.status == 'active',
        )
    )
    if enrollment is None:
        raise SprintError(status_code=400, code='NOT_ENROLLED', message_vi='Hãy bấm Nhận lịch nhóm trước khi chốt ngày học.')

    completed = list(enrollment.completed_days_json or [])
    if day_index not in completed:
        completed.append(day_index)
        enrollment.completed_days_json = sorted(completed)
        enrollment.updated_at = _now_utc()

    active_enrolls = list(
        db.scalars(
            select(GroupAlarmEnrollment).where(
                GroupAlarmEnrollment.sprint_id == sprint.id,
                GroupAlarmEnrollment.status == 'active',
            )
        )
    )
    total_active = len(active_enrolls)
    done_count = sum(1 for e in active_enrolls if day_index in (e.completed_days_json or []))
    required = max(1, math.ceil(total_active * 0.6))
    day_target_met = total_active > 0 and done_count >= required
    if day_target_met and day_row.status != 'done':
        day_row.status = 'done'

    streak_bonus_awarded = not after_2330
    if streak_bonus_awarded:
        existing_care = db.scalar(
            select(CommitmentPetCare).where(
                CommitmentPetCare.group_id == sprint.group_id,
                CommitmentPetCare.user_id == user_id,
                CommitmentPetCare.local_date == day_row.local_date,
                CommitmentPetCare.source_type == 'sprint_day',
            )
        )
        if existing_care is None:
            db.add(
                CommitmentPetCare(
                    group_id=sprint.group_id,
                    user_id=user_id,
                    local_date=day_row.local_date,
                    source_type='sprint_day',
                    source_id=f'{sprint.id}:d{day_index}',
                    xp_delta=10,
                )
            )

    all_days = list(db.scalars(select(StudySprintDay).where(StudySprintDay.sprint_id == sprint.id)))
    if all_days and all(d.status == 'done' for d in all_days):
        sprint.status = 'completed'
        sprint.updated_at = _now_utc()

    db.commit()
    return {
        'sprintId': sprint.id,
        'dayIndex': day_index,
        'dayStatus': day_row.status,
        'doneCount': done_count,
        'enrolledCount': total_active,
        'requiredForGroupTarget': required,
        'groupTargetMet': day_target_met,
        'streakBonusAwarded': streak_bonus_awarded,
        'noteVi': (
            'Đã lưu tiến độ. Sau 23h30 không tính thưởng chuỗi nhóm để bảo vệ giấc ngủ.'
            if after_2330
            else ('Cả nhóm đã đạt mốc >= 60% hôm nay!' if day_target_met else f'Đã ghi nhận {done_count}/{required} bạn xong ca.')
        ),
    }
