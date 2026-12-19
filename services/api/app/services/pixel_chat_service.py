"""Chat 2 tang Pixel (Lobby + Nhom 3 pha), khoa chat tu do trong ca & Bien lai ca hoc (T188).

Bat bien:
- Khi dong ho nhom dang chay (`phase='focus_running'`), chan chat tu do (`403 CHAT_LOCKED_DURING_FOCUS`),
  chi cho 3 tin hieu pixel 1 cham: `focusing`, `cheer`, `break5`.
- Sanh Lobby chi tra khung mau Ma tran cong khai — loc sach `source_text`, `source_file_name`, email.
- Bien lai ca hoc giu nguyen so phut hoc that; ca ket thuc sau `23h30` (`Asia/Ho_Chi_Minh`)
  co `streakBonusAwarded = False` de bao ve giac ngu.
"""

from __future__ import annotations

from datetime import datetime, timezone
import re
from typing import Any
from zoneinfo import ZoneInfo

from sqlalchemy import desc, select
from sqlalchemy.orm import Session

from app.db.models import CommitmentGroupMember, ExamMatrix, ExamMatrixCell, StudySprint, User

VN_TZ = ZoneInfo('Asia/Ho_Chi_Minh')
_EMAIL_RE = re.compile(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}')

ONE_TAP_SIGNALS: dict[str, str] = {
    'focusing': 'Đang tập trung',
    'cheer': 'Cố lên',
    'break5': 'Nghỉ 5p',
}


class PixelChatError(Exception):
    def __init__(self, *, status_code: int, code: str, message_vi: str) -> None:
        super().__init__(message_vi)
        self.status_code = status_code
        self.code = code
        self.message_vi = message_vi


def _now_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


def _strip_emails(text: str) -> str:
    return _EMAIL_RE.sub('[đã ẩn]', str(text or '')).strip()


def require_group_member(db: Session, *, group_id: str, user_id: str) -> CommitmentGroupMember:
    row = db.scalar(
        select(CommitmentGroupMember).where(
            CommitmentGroupMember.group_id == group_id,
            CommitmentGroupMember.user_id == user_id,
            CommitmentGroupMember.status == 'active',
        )
    )
    if row is None:
        raise PixelChatError(
            status_code=403,
            code='FORBIDDEN_GROUP_MEMBER',
            message_vi='Bạn chưa thuộc nhóm học tập này.',
        )
    return row


def resolve_group_chat_phase(
    db: Session,
    *,
    group_id: str,
    requested_phase: str | None = None,
) -> str:
    if requested_phase in {'pre_shift', 'focus_running', 'tea_break'}:
        return requested_phase
    active_sprint = db.scalar(
        select(StudySprint).where(
            StudySprint.group_id == group_id,
            StudySprint.status == 'active',
        )
    )
    if active_sprint is not None:
        return 'pre_shift'
    return 'tea_break'


def post_group_pixel_message(
    db: Session,
    *,
    message_store: dict[str, list[dict[str, Any]]],
    group_id: str,
    user: User,
    phase: str,
    signal_key: str | None = None,
    text_vi: str = '',
) -> dict[str, Any]:
    require_group_member(db, group_id=group_id, user_id=user.id)
    clean_phase = resolve_group_chat_phase(db, group_id=group_id, requested_phase=phase)
    clean_signal = (signal_key or '').strip().lower() or None

    if clean_phase == 'focus_running':
        if clean_signal not in ONE_TAP_SIGNALS:
            raise PixelChatError(
                status_code=403,
                code='CHAT_LOCKED_DURING_FOCUS',
                message_vi='Trong ca tập trung chỉ gửi nhanh 3 tín hiệu pixel (Đang tập trung, Cố lên, Nghỉ 5p).',
            )
        body = ONE_TAP_SIGNALS[clean_signal]
    else:
        if clean_signal in ONE_TAP_SIGNALS:
            body = ONE_TAP_SIGNALS[clean_signal]
        else:
            body = _strip_emails(text_vi)[:240]
            if not body:
                raise PixelChatError(
                    status_code=422,
                    code='EMPTY_MESSAGE',
                    message_vi='Hãy nhập tin nhắn hoặc chọn 1 tín hiệu nhanh.',
                )

    entry = {
        'id': f'msg_{len(message_store.get(group_id, [])) + 1}_{int(datetime.now(timezone.utc).timestamp())}',
        'groupId': group_id,
        'senderUserId': user.id,
        'senderAlias': user.alias or 'Bạn học',
        'phase': clean_phase,
        'signalKey': clean_signal,
        'textVi': body,
        'isOneTap': bool(clean_signal in ONE_TAP_SIGNALS),
        'sentAtIso': _now_iso(),
    }
    bucket = message_store.setdefault(group_id, [])
    bucket.append(entry)
    if len(bucket) > 60:
        del bucket[:-60]
    return entry


def sanitize_lobby_matrix_template(
    matrix: ExamMatrix,
    cells: list[ExamMatrixCell],
) -> dict[str, Any]:
    """Lọc sạch source_text, tên file, email và ảnh gốc trước khi đưa ra Sảnh Lobby."""
    return {
        'matrixId': matrix.id,
        'scope': 'community_template',
        'subjectCode': matrix.subject_code,
        'gradeLevel': matrix.grade_level,
        'titleVi': _strip_emails(matrix.title_vi),
        'cellCount': len(cells),
        'cellTopics': [
            {
                'topicTitleVi': _strip_emails(c.topic_title_vi),
                'weightPoints': float(c.weight_points or 1.0),
                'difficultyBand': c.difficulty_band,
            }
            for c in cells
        ],
    }


def list_lobby_matrix_templates(db: Session) -> list[dict[str, Any]]:
    rows = list(
        db.scalars(
            select(ExamMatrix)
            .where(
                ExamMatrix.scope.in_(('community_template', 'community')),
                ExamMatrix.status == 'active',
            )
            .order_by(desc(ExamMatrix.updated_at))
            .limit(20)
        )
    )
    out: list[dict[str, Any]] = []
    for m in rows:
        cells = list(
            db.scalars(
                select(ExamMatrixCell)
                .where(ExamMatrixCell.matrix_id == m.id, ExamMatrixCell.user_confirmed.is_(True))
                .order_by(ExamMatrixCell.order_index)
            )
        )
        out.append(sanitize_lobby_matrix_template(m, cells))
    return out


def build_study_receipt(
    *,
    shift_id: str,
    started_at_iso: str,
    ended_at_iso: str,
    subject_label_vi: str,
    matrix_title_vi: str,
    burned_minutes: int,
    correct_count: int,
    total_count: int,
    broken_armor_cells: list[str],
    companions: list[str],
) -> dict[str, Any]:
    """Tạo Biên lai ca học pixel; chặn thưởng chuỗi sau 23h30 (giờ VN)."""
    try:
        end_dt = datetime.fromisoformat(ended_at_iso.replace('Z', '+00:00'))
    except ValueError:
        end_dt = datetime.now(timezone.utc)
    if end_dt.tzinfo is None:
        end_dt = end_dt.replace(tzinfo=timezone.utc)
    end_vn = end_dt.astimezone(VN_TZ)
    after_2330 = (end_vn.hour * 60 + end_vn.minute) > (23 * 60 + 30)

    safe_total = max(0, int(total_count or 0))
    safe_correct = max(0, min(safe_total, int(correct_count or 0)))
    safe_minutes = max(0, int(burned_minutes or 0))
    streak_bonus_awarded = (not after_2330) and safe_minutes >= 15

    return {
        'shiftId': shift_id,
        'startedAtIso': started_at_iso,
        'endedAtIso': ended_at_iso,
        'endedLocalTimeVi': end_vn.strftime('%H:%M'),
        'subjectLabelVi': subject_label_vi,
        'matrixTitleVi': matrix_title_vi or 'Ôn tập tự do',
        'burnedMinutes': safe_minutes,
        'correctCount': safe_correct,
        'totalCount': safe_total,
        'brokenArmorCells': [c for c in broken_armor_cells if str(c).strip()],
        'companions': [a for a in companions if str(a).strip()],
        'streakBonusAwarded': streak_bonus_awarded,
        'noteVi': (
            'Đã lưu đủ phút học. Ca kết thúc sau 23h30 không tính thưởng chuỗi để bảo vệ giấc ngủ.'
            if after_2330
            else ('Hoàn thành ca học trọn vẹn!' if streak_bonus_awarded else 'Đã ghi nhận phiên học.')
        ),
    }
