"""Tu de cu mon hoc theo ngay cho Ca nhan (TKB + Ma tran + do yeu) & Nhom cung to hop (T191)."""

from __future__ import annotations

from datetime import date, datetime, timedelta, timezone
import hashlib
from typing import Any
from zoneinfo import ZoneInfo

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.db.models import (
    Alarm,
    CommitmentGroupMember,
    ExamMatrix,
    StudySprint,
    StudySprintDay,
    TimetableSlot,
    TopicProgress,
    User,
)
from app.services.ai_system_prompts import subject_display_vi
from app.services.eduskills_adapter import normalize_subject_code

VN_TZ = ZoneInfo('Asia/Ho_Chi_Minh')
DEFAULT_CORE_SUBJECTS: tuple[str, ...] = ('TOAN', 'VAT_LY', 'HOA_HOC', 'NGU_VAN', 'TIENG_ANH')


def _today_vn(ref_date: date | None = None) -> date:
    return ref_date or datetime.now(timezone.utc).astimezone(VN_TZ).date()


def _user_subjects(user: User) -> list[str]:
    raw = [normalize_subject_code(str(s)) for s in (user.selected_subjects_json or []) if str(s).strip()]
    deduped = list(dict.fromkeys(r for r in raw if r))
    return deduped or list(DEFAULT_CORE_SUBJECTS)


def pick_daily_subject_for_user(
    db: Session,
    *,
    user: User,
    yesterday_subject: str | None = None,
    ref_date: date | None = None,
) -> dict[str, Any]:
    """Chấm điểm từng môn của user để đề cử 1 môn hợp lý nhất (không random mù)."""
    today = _today_vn(ref_date)
    tomorrow = today + timedelta(days=1)
    today_wd = today.isoweekday()
    tomorrow_wd = tomorrow.isoweekday()
    yest = normalize_subject_code(yesterday_subject) if yesterday_subject else ''

    candidates = _user_subjects(user)

    # TKB hôm nay & ngày mai
    tt_rows = list(db.scalars(select(TimetableSlot).where(TimetableSlot.user_id == user.id)))
    alarm_rows = list(db.scalars(select(Alarm).where(Alarm.user_id == user.id, Alarm.enabled.is_(True))))
    today_tt = {normalize_subject_code(r.subject_code) for r in tt_rows if r.weekday == today_wd}
    tomorrow_tt = {normalize_subject_code(r.subject_code) for r in tt_rows if r.weekday == tomorrow_wd}

    # Ma trận đang active sắp thi
    matrices = list(
        db.scalars(
            select(ExamMatrix).where(
                ExamMatrix.owner_user_id == user.id,
                ExamMatrix.status == 'active',
            )
        )
    )
    # Không tự bịa gợi ý "Hôm nay cần ôn gì" khi người dùng chưa thiết lập bất kỳ lịch học, báo thức hay ma trận nào.
    if not tt_rows and not alarm_rows and not matrices:
        return {
            'localDate': today.isoformat(),
            'hasSchedule': False,
            'recommended': None,
            'alternatives': [],
            'reasonVi': 'Bạn chưa đặt lịch học hay giờ hẹn nào. Hãy tự chọn môn hoặc thêm giờ học trước nhé.',
        }
    soon_exam_days: dict[str, int] = {}
    for m in matrices:
        if not m.exam_date:
            continue
        try:
            days_left = (date.fromisoformat(m.exam_date[:10]) - today).days
        except ValueError:
            continue
        if 0 <= days_left <= 7:
            code = normalize_subject_code(m.subject_code)
            prev = soon_exam_days.get(code)
            if prev is None or days_left < prev:
                soon_exam_days[code] = days_left

    # Độ yếu theo TopicProgress
    progress_rows = list(db.scalars(select(TopicProgress).where(TopicProgress.user_id == user.id)))
    subj_stats: dict[str, list[int]] = {}
    for row in progress_rows:
        code = normalize_subject_code(row.subject_code)
        bucket = subj_stats.setdefault(code, [0, 0])
        bucket[0] += int(row.attempts or 0)
        bucket[1] += int(row.correct or 0)

    scored: list[dict[str, Any]] = []
    for code in candidates:
        score = 0
        reasons: list[str] = []

        exam_left = soon_exam_days.get(code)
        if exam_left is not None:
            score += 40
            reasons.append('Kiểm tra hôm nay' if exam_left == 0 else f'Kiểm tra sau {exam_left} ngày')

        if code in today_tt or code in tomorrow_tt:
            score += 30
            reasons.append('Có tiết hôm nay' if code in today_tt else 'Có tiết sáng mai')

        att, cor = subj_stats.get(code, [0, 0])
        if att == 0 or (cor / float(att)) < 0.6:
            score += 25
            reasons.append('Cần củng cố thêm' if att > 0 else 'Chưa luyện gần đây')

        # Giảm ưu tiên môn vừa học hôm qua (trừ khi sắp thi <= 3 ngày)
        if yest and code == yest and (exam_left is None or exam_left > 3):
            score -= 35

        # Tie-breaker tất định theo ngày để ổn định khi user F5
        tie = int(hashlib.sha256(f'{user.id}:{today.isoformat()}:{code}'.encode('utf-8')).hexdigest()[:6], 16)
        scored.append(
            {
                'subjectCode': code,
                'subjectLabelVi': subject_display_vi(code),
                'score': score,
                'tie': tie,
                'reasonVi': ' · '.join(reasons[:2]) if reasons else 'Đề cử xoay vòng theo ngày',
            }
        )

    scored.sort(key=lambda item: (-item['score'], -item['tie']))
    best = scored[0]
    alts = [
        {
            'subjectCode': x['subjectCode'],
            'subjectLabelVi': x['subjectLabelVi'],
            'reasonVi': x['reasonVi'],
        }
        for x in scored[1:4]
    ]
    return {
        'localDate': today.isoformat(),
        'hasSchedule': True,
        'recommended': {
            'subjectCode': best['subjectCode'],
            'subjectLabelVi': best['subjectLabelVi'],
            'reasonVi': best['reasonVi'],
        },
        'alternatives': alts,
    }


def pick_daily_subject_for_group(
    db: Session,
    *,
    group_id: str,
    user_id: str,
    ref_date: date | None = None,
) -> dict[str, Any]:
    """Đề cử môn đồng thuận cho nhóm: chỉ xét môn 100% thành viên cùng có (`CONG_NGHE_CN`/`NN` tách riêng)."""
    today = _today_vn(ref_date)
    members = list(
        db.scalars(
            select(CommitmentGroupMember).where(
                CommitmentGroupMember.group_id == group_id,
                CommitmentGroupMember.status == 'active',
            )
        )
    )
    if not any(m.user_id == user_id for m in members):
        return {'errorCode': 'FORBIDDEN_GROUP_MEMBER', 'messageVi': 'Bạn chưa thuộc nhóm học tập này.'}

    # 1. Nếu có StudySprint đang active và có lịch hôm nay -> đi theo đúng Ma trận nhóm!
    active_sprints = list(
        db.scalars(
            select(StudySprint).where(
                StudySprint.group_id == group_id,
                StudySprint.status == 'active',
            )
        )
    )
    for sp in active_sprints:
        day_row = db.scalar(
            select(StudySprintDay).where(
                StudySprintDay.sprint_id == sp.id,
                StudySprintDay.local_date == today.isoformat(),
                StudySprintDay.status != 'cancelled',
            )
        )
        if day_row is not None:
            return {
                'groupId': group_id,
                'localDate': today.isoformat(),
                'source': 'sprint_matrix',
                'commonSubjects': [sp.subject_code],
                'recommended': {
                    'subjectCode': sp.subject_code,
                    'subjectLabelVi': subject_display_vi(sp.subject_code),
                    'reasonVi': f'Theo lịch Chặng nhóm: {day_row.topic_title_vi}',
                },
            }

    # 2. Tính giao tập môn học của 100% thành viên active
    member_users = [db.scalar(select(User).where(User.id == m.user_id)) for m in members]
    valid_users = [u for u in member_users if u is not None]
    common_set: set[str] | None = None
    for u in valid_users:
        s_set = set(_user_subjects(u))
        common_set = s_set if common_set is None else (common_set & s_set)
    common_subjects = sorted(common_set or set())
    if not common_subjects:
        return {
            'groupId': group_id,
            'localDate': today.isoformat(),
            'source': 'no_common_subject',
            'commonSubjects': [],
            'recommended': None,
            'messageVi': 'Các thành viên hiện chưa có môn chung trùng nhau. Hãy kiểm tra lại tổ hợp môn.',
        }

    # 3. Cộng điểm TKB đa số + số thành viên yếu, hòa điểm thì seed cố định theo group_id + ngày
    today_wd = today.isoweekday()
    tomorrow_wd = (today + timedelta(days=1)).isoweekday()
    member_ids = [u.id for u in valid_users]
    tt_rows = list(db.scalars(select(TimetableSlot).where(TimetableSlot.user_id.in_(member_ids))))
    tp_rows = list(db.scalars(select(TopicProgress).where(TopicProgress.user_id.in_(member_ids))))

    scored: list[tuple[int, int, str, str]] = []
    for code in common_subjects:
        tt_votes = len({r.user_id for r in tt_rows if r.weekday in (today_wd, tomorrow_wd) and normalize_subject_code(r.subject_code) == code})
        weak_votes = len({r.user_id for r in tp_rows if normalize_subject_code(r.subject_code) == code and int(r.attempts or 0) > 0 and (int(r.correct or 0) / float(r.attempts)) < 0.6})
        score = tt_votes * 30 + weak_votes * 20
        seed = int(hashlib.sha256(f'{group_id}:{today.isoformat()}:{code}'.encode('utf-8')).hexdigest()[:6], 16)
        reason_parts: list[str] = []
        if tt_votes > 0:
            reason_parts.append(f'{tt_votes}/{len(valid_users)} bạn có tiết hôm nay/mai')
        if weak_votes > 0:
            reason_parts.append(f'{weak_votes} bạn cần củng cố')
        reason_vi = ' · '.join(reason_parts) if reason_parts else 'Xoay vòng đồng thuận trong tổ hợp chung'
        scored.append((score, seed, code, reason_vi))

    scored.sort(key=lambda item: (-item[0], -item[1]))
    _, _, best_code, best_reason = scored[0]
    return {
        'groupId': group_id,
        'localDate': today.isoformat(),
        'source': 'group_consensus',
        'commonSubjects': common_subjects,
        'recommended': {
            'subjectCode': best_code,
            'subjectLabelVi': subject_display_vi(best_code),
            'reasonVi': best_reason,
        },
    }
