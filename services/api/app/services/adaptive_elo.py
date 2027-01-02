"""Tầng học thích nghi Shifted-Logistic Elo + FSRS-6 DSR (`T222`).

Nguyên tắc thiết kế:
- Công thức Shifted-Logistic Elo chuẩn hóa có sàn đoán mò theo định dạng QĐ 764:
    P = g + (1 - g) / (1 + 10 ** ((D - theta) / 400))
  trong đó:
    - MCQ_4 / MULTIPLE_CHOICE -> g = 0.25
    - TRUE_FALSE / TRUE_FALSE_4 -> g = 0.50
    - SHORT_ANSWER / SHORT_4CHAR -> g = 0.00
- Điểm năng lực `theta` chặn trong `[600, 2200]`, mặc định `1000.0`.
- Hệ số học `K` thích nghi theo số lượt làm, `response_ms` và `hint_count`.
- Tích hợp `fsrs6_scheduler.py` (DSR + nâng `desired_retention = 0.94` cục bộ ở vách điểm 3/4 -> 4/4 Phần II).
- Toàn bộ nhãn trả ra học sinh thuần tiếng Việt đời thường, TUYỆT ĐỐI KHÔNG chứa từ ngữ kỹ thuật cấm.
"""

from __future__ import annotations

from datetime import datetime, timedelta, timezone
import json
import math
import re
from typing import Any
import uuid

from sqlalchemy import DateTime, Float, Integer, String, Text, UniqueConstraint, select
from sqlalchemy.orm import Mapped, Session, mapped_column

from app.db.base import Base
from app.services.fsrs6_scheduler import (
    CLIFF_DESIRED_RETENTION,
    DEFAULT_DESIRED_RETENTION,
    optimize_qd764_part2_subitems,
    retrievability,
    review_fsrs6_card,
)

THETA_MIN = 600.0
THETA_MAX = 2200.0
THETA_DEFAULT = 1000.0

GUESS_FLOOR_BY_FORMAT: dict[str, float] = {
    'MCQ_4': 0.25,
    'MULTIPLE_CHOICE': 0.25,
    'TRUE_FALSE': 0.50,
    'TRUE_FALSE_4': 0.50,
    'SHORT_ANSWER': 0.00,
    'SHORT_4CHAR': 0.00,
}

DIFFICULTY_BY_TIER: dict[int, float] = {
    1: 850.0,
    2: 1000.0,
    3: 1220.0,
    4: 1460.0,
}

CHALLENGE_LABELS_VI: dict[int, str] = {
    1: 'Khởi động',
    2: 'Vừa sức',
    3: 'Nâng cao',
    4: 'Chinh phục',
}

BANNED_STUDENT_JARGON_RE = re.compile(
    r'\b(?:Elo|FSRS|API|LLM|JSON|RAG|Prompt|Token|Debug|Mock|Fallback|Schema|Fine-tune|LaTeX)\b',
    flags=re.IGNORECASE,
)

VN_TZ = timezone(timedelta(hours=7))


def _utc_now() -> datetime:
    return datetime.now(timezone.utc)


def _as_utc(dt: datetime | None) -> datetime | None:
    if dt is None:
        return None
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def _clamp(val: float, lo: float, hi: float) -> float:
    return max(lo, min(hi, float(val)))


class AdaptiveTopicMastery(Base):
    __tablename__ = 'adaptive_topic_mastery'
    __table_args__ = (
        UniqueConstraint('user_id', 'subject_code', 'topic_code', name='uq_adaptive_user_subj_topic'),
        {'extend_existing': True},
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=lambda: f'atm_{uuid.uuid4().hex[:16]}')
    user_id: Mapped[str] = mapped_column(String(128), index=True, nullable=False)
    subject_code: Mapped[str] = mapped_column(String(32), index=True, nullable=False)
    topic_code: Mapped[str] = mapped_column(String(128), index=True, nullable=False)

    theta: Mapped[float] = mapped_column(Float, nullable=False, default=THETA_DEFAULT)
    attempts: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    correct_count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    avg_response_ms: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    total_hints: Mapped[int] = mapped_column(Integer, nullable=False, default=0)

    fsrs_stability: Mapped[float] = mapped_column(Float, nullable=False, default=1.0)
    fsrs_difficulty: Mapped[float] = mapped_column(Float, nullable=False, default=5.0)
    fsrs_reps: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    fsrs_lapses: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    desired_retention: Mapped[float] = mapped_column(Float, nullable=False, default=DEFAULT_DESIRED_RETENTION)
    next_review_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    sub_items_json: Mapped[str] = mapped_column(Text, nullable=False, default='[]')
    last_outcome: Mapped[str] = mapped_column(String(32), nullable=False, default='new')

    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=_utc_now)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=_utc_now, onupdate=_utc_now)


def ensure_adaptive_table(db: Session) -> None:
    AdaptiveTopicMastery.__table__.create(bind=db.get_bind(), checkfirst=True)


def guess_floor_for_format(question_format: str) -> float:
    fmt = str(question_format or 'MCQ_4').strip().upper()
    return GUESS_FLOOR_BY_FORMAT.get(fmt, 0.25)


def shifted_logistic_probability(theta: float, difficulty_rating: float, guess_floor: float) -> float:
    """Xác suất trả lời đúng có sàn đoán mò: P = g + (1 - g) / (1 + 10^((D - theta) / 400))."""
    g = _clamp(guess_floor, 0.0, 0.75)
    t = _clamp(theta, THETA_MIN, THETA_MAX)
    d = _clamp(difficulty_rating, THETA_MIN, THETA_MAX)
    exponent = _clamp((d - t) / 400.0, -10.0, 10.0)
    return g + (1.0 - g) / (1.0 + (10.0 ** exponent))


def compute_adaptive_k(
    *,
    attempts_before: int,
    response_ms: int | None = None,
    hint_count: int = 0,
    is_correct: bool = False,
) -> float:
    """Tính hệ số bước nhảy thích nghi theo số lượt làm, thời gian phản hồi và số lần mở gợi ý."""
    # Học sinh mới ổn định nhanh hơn; sau nhiều lượt bước nhảy dịu lại
    base_k = 44.0 / (1.0 + 0.08 * max(0, int(attempts_before)))
    base_k = _clamp(base_k, 14.0, 44.0)

    # Điều chỉnh theo thời gian trả lời
    speed_mult = 1.0
    if response_ms is not None and response_ms > 0:
        if response_ms < 1500:
            # Bấm quá nhanh (<1.5s): giảm biến động để tránh nhiễu đoán bừa
            speed_mult = 0.65
        elif response_ms <= 12000 and is_correct:
            # Giải nhanh và chắc chắn
            speed_mult = 1.18
        elif response_ms >= 90000:
            # Làm chậm / đang thấm mệt
            speed_mult = 0.85

    # Điều chỉnh theo số lần mở gợi ý của Linh
    hints = max(0, int(hint_count or 0))
    if is_correct:
        hint_mult = max(0.35, 1.0 - 0.22 * hints)
    else:
        hint_mult = min(1.15, 1.0 + 0.05 * hints)

    return _clamp(base_k * speed_mult * hint_mult, 6.0, 56.0)


def update_shifted_logistic_theta(
    *,
    theta: float,
    difficulty_rating: float,
    question_format: str,
    is_correct: bool,
    attempts_before: int = 0,
    response_ms: int | None = None,
    hint_count: int = 0,
) -> tuple[float, float, float]:
    """Cập nhật theta sau một câu trả lời. Trả về `(new_theta, expected_p, k_used)`."""
    g = guess_floor_for_format(question_format)
    expected_p = shifted_logistic_probability(theta, difficulty_rating, g)
    actual = 1.0 if is_correct else 0.0
    k_val = compute_adaptive_k(
        attempts_before=attempts_before,
        response_ms=response_ms,
        hint_count=hint_count,
        is_correct=is_correct,
    )
    delta = k_val * (actual - expected_p)
    new_theta = _clamp(theta + delta, THETA_MIN, THETA_MAX)
    return round(new_theta, 2), round(expected_p, 4), round(k_val, 2)


def theta_to_mastery_percent(theta: float) -> int:
    # Ánh xạ mượt [600, 2200] -> [0, 100] (mốc mặc định 1000 -> 25..38)
    ratio = _clamp((float(theta) - 650.0) / (1750.0 - 650.0), 0.0, 1.0)
    return int(round(ratio * 100))


def mastery_band_vi(mastery_percent: int) -> str:
    pct = max(0, min(100, int(mastery_percent)))
    if pct < 40:
        return 'Cần củng cố'
    if pct < 65:
        return 'Đang lên tay'
    if pct < 85:
        return 'Vững kiến thức'
    return 'Làm chủ'


def theta_to_challenge_tier(theta: float) -> tuple[int, str]:
    t = float(theta)
    if t < 930.0:
        tier = 1
    elif t < 1130.0:
        tier = 2
    elif t < 1360.0:
        tier = 3
    else:
        tier = 4
    return tier, CHALLENGE_LABELS_VI[tier]


def linh_hint_mode_for_mastery(mastery_percent: int) -> tuple[str, str]:
    if mastery_percent < 45:
        return 'step_by_step', 'Gợi ý nhỏ từng bước'
    if mastery_percent < 78:
        return 'guided_nudge', 'Gợi mở ngắn vừa sức'
    return 'concise_check', 'Nhắc kiểm tra nhanh'


def resolve_local_hour(local_hour: int | None = None) -> int:
    if local_hour is not None:
        return int(local_hour) % 24
    return datetime.now(VN_TZ).hour


def khoi_pace_and_drink_vi(
    *,
    local_hour: int | None = None,
    avg_response_ms: int = 0,
    mastery_percent: int = 35,
    recent_miss: bool = False,
) -> tuple[str, str]:
    """Đề xuất nhịp nghỉ và đồ uống của Khôi — tuyệt đối KHÔNG gợi ý cà phê sau 20:00."""
    hour = resolve_local_hour(local_hour)
    is_evening_or_night = hour >= 20 or hour < 5
    is_slow_or_tired = avg_response_ms >= 65000 or recent_miss

    if is_evening_or_night:
        if hour >= 22 or hour < 5:
            return (
                'Đã khuya rồi, làm gọn thêm 1–2 câu rồi nghỉ sớm để mai tỉnh táo nhé.',
                'Nước ấm',
            )
        if is_slow_or_tired:
            return (
                'Buổi tối nhịp hơi chậm lại rồi, nghỉ 5 phút thả lỏng mắt trước khi làm tiếp nhé.',
                'Trà hoa cúc ấm',
            )
        return (
            'Buổi tối giữ nhịp nhẹ nhàng, ưu tiên ôn chắc bài cũ thay vì ép làm quá sức.',
            'Sữa ấm ít đường',
        )

    if 5 <= hour < 10:
        if is_slow_or_tired:
            return (
                'Sáng mới dậy còn ngái ngủ, khởi động bằng một câu vừa sức rồi tăng dần nhé.',
                'Trà gừng ấm',
            )
        return (
            'Buổi sáng đầu óc thoáng nhất, rất hợp để xử lý 3–5 câu trọng tâm.',
            'Cà phê sữa nhẹ',
        )

    if is_slow_or_tired:
        return (
            'Nhịp làm hơi chậm dần, dừng 3 phút vươn vai uống nước rồi quay lại làm câu dễ hơn.',
            'Trà chanh mật ong',
        )
    if mastery_percent >= 75:
        return (
            'Phong độ đang rất ổn, bạn thử đẩy nhịp lên nhóm câu khó hơn một bậc nhé.',
            'Trà đào cam sả',
        )
    return (
        'Nhịp học đều tay lắm, giữ khoảng nghỉ ngắn sau mỗi 25 phút để nhớ lâu.',
        'Nước mát lá dứa',
    )


def _canonical_topic(raw: str | None) -> str:
    clean = str(raw or 'tong_hop').strip().lower()
    clean = re.sub(r'[^a-z0-9_]+', '_', clean).strip('_')
    return clean or 'tong_hop'


def _canonical_subject(raw: str | None) -> str:
    clean = str(raw or 'TOAN').strip().upper()
    aliases = {
        'MATH': 'TOAN',
        'PHYSICS': 'VAT_LY',
        'VAT_LI': 'VAT_LY',
        'CHEMISTRY': 'HOA_HOC',
        'BIOLOGY': 'SINH_HOC',
        'HISTORY': 'LICH_SU',
        'GEOGRAPHY': 'DIA_LY',
        'ENGLISH': 'TIENG_ANH',
        'LITERATURE': 'NGU_VAN',
        'INFORMATICS': 'TIN_HOC',
        'GDCD': 'GDKT_PL',
        'CONG_NGHE': 'CONG_NGHE_CN',
    }
    return aliases.get(clean, clean or 'TOAN')


def _fsrs_rating_from_attempt(*, is_correct: bool, hint_count: int, response_ms: int | None) -> int:
    if not is_correct:
        return 1  # Quên
    if hint_count >= 2 or (response_ms is not None and response_ms >= 75000):
        return 2  # Khó
    if hint_count == 0 and response_ms is not None and 1500 <= response_ms <= 12000:
        return 4  # Dễ
    return 3  # Ổn


def _serialize_topic_row(row: AdaptiveTopicMastery, *, now_utc: datetime) -> dict[str, Any]:
    pct = theta_to_mastery_percent(row.theta)
    band = mastery_band_vi(pct)
    tier, tier_label = theta_to_challenge_tier(row.theta)
    next_rev = _as_utc(row.next_review_at)
    updated = _as_utc(row.updated_at) or now_utc
    elapsed_days = max(0.0, (now_utc - updated).total_seconds() / 86400.0)
    recall_pct = int(round(retrievability(elapsed_days, max(0.1, float(row.fsrs_stability or 1.0))) * 100))
    due = bool(next_rev is not None and next_rev <= now_utc)
    try:
        sub_items = json.loads(row.sub_items_json or '[]')
        if not isinstance(sub_items, list):
            sub_items = []
    except Exception:
        sub_items = []
    return {
        'subjectCode': row.subject_code,
        'topicCode': row.topic_code,
        'masteryPercent': pct,
        'masteryBandVi': band,
        'challengeTier': tier,
        'challengeLabelVi': tier_label,
        'attempts': int(row.attempts or 0),
        'correctCount': int(row.correct_count or 0),
        'avgResponseMs': int(row.avg_response_ms or 0),
        'totalHints': int(row.total_hints or 0),
        'recallPercent': recall_pct,
        'targetRecallPercent': int(round(float(row.desired_retention or DEFAULT_DESIRED_RETENTION) * 100)),
        'dueForReview': due,
        'nextReviewAt': next_rev.isoformat() if next_rev else None,
        'cliffBoostActive': float(row.desired_retention or DEFAULT_DESIRED_RETENTION) >= 0.93,
        'lastOutcome': row.last_outcome,
        'part2SubItems': sub_items,
    }


def _pick_boss_recommendation(
    *,
    subject_code: str,
    topic_summaries: list[dict[str, Any]],
) -> dict[str, Any]:
    if not topic_summaries:
        return {
            'npcId': 'minh',
            'subjectCode': subject_code,
            'topicCode': 'tong_hop',
            'titleVi': 'Khởi động sổ tay cùng Minh',
            'reasonVi': 'Làm vài câu đầu tiên để Minh đánh dấu đúng phần bạn cần ôn chắc nhất.',
            'dueForReview': False,
        }
    # Ưu tiên chủ đề đã đến lịch ôn + đang hổng hoặc vách điểm 3/4 -> 4/4
    ranked = sorted(
        topic_summaries,
        key=lambda t: (
            0 if t.get('dueForReview') else 1,
            0 if t.get('cliffBoostActive') else 1,
            int(t.get('masteryPercent', 50)),
            -int(t.get('attempts', 0)),
        ),
    )
    top = ranked[0]
    topic_code = str(top['topicCode'])
    if top.get('cliffBoostActive'):
        reason = f'Bạn đã nắm chắc 3/4 ý ở {topic_code}, chỉ cần ôn thêm 1 ý còn vướng để lấy trọn điểm.'
    elif top.get('dueForReview'):
        reason = f'Chủ đề {topic_code} đã đến hẹn ôn lại để khỏi quên kiến thức vừa học.'
    elif int(top.get('masteryPercent', 50)) < 45:
        reason = f'Minh gợi ý gặp lại chủ đề {topic_code} để củng cố gốc trước khi tăng tốc.'
    else:
        reason = f'Chủ đề {topic_code} đang tiến bộ tốt, đánh thêm 1 lượt nữa để lên mốc vững chắc.'
    return {
        'npcId': 'minh',
        'subjectCode': subject_code,
        'topicCode': topic_code,
        'titleVi': f'Ôn trọng tâm: {topic_code.replace("_", " ")}',
        'reasonVi': reason,
        'dueForReview': bool(top.get('dueForReview')),
    }


def record_adaptive_attempt(
    db: Session,
    *,
    user_id: str,
    subject_code: str,
    topic_code: str,
    question_format: str = 'MCQ_4',
    is_correct: bool,
    difficulty_tier: int = 2,
    difficulty_rating: float | None = None,
    response_ms: int | None = None,
    hint_count: int = 0,
    local_hour: int | None = None,
    part2_sub_items: list[dict[str, Any]] | None = None,
    now_utc: datetime | None = None,
) -> dict[str, Any]:
    """Cập nhật mức độ làm chủ (Shifted-Logistic Elo + DSR lịch ôn) và trả về gợi ý thuần Việt."""
    ensure_adaptive_table(db)
    subj = _canonical_subject(subject_code)
    topic = _canonical_topic(topic_code)
    eff_now = _as_utc(now_utc) or _utc_now()
    safe_tier = max(1, min(4, int(difficulty_tier or 2)))
    diff_rating = float(difficulty_rating) if difficulty_rating is not None else DIFFICULTY_BY_TIER[safe_tier]
    hints = max(0, int(hint_count or 0))
    resp_ms = max(0, int(response_ms)) if response_ms is not None else None

    row = db.scalar(
        select(AdaptiveTopicMastery).where(
            AdaptiveTopicMastery.user_id == str(user_id),
            AdaptiveTopicMastery.subject_code == subj,
            AdaptiveTopicMastery.topic_code == topic,
        )
    )
    is_new = row is None
    if row is None:
        row = AdaptiveTopicMastery(
            user_id=str(user_id),
            subject_code=subj,
            topic_code=topic,
            theta=THETA_DEFAULT,
            attempts=0,
            correct_count=0,
            avg_response_ms=0,
            total_hints=0,
            fsrs_stability=1.0,
            fsrs_difficulty=5.0,
            fsrs_reps=0,
            fsrs_lapses=0,
            desired_retention=DEFAULT_DESIRED_RETENTION,
            sub_items_json='[]',
            last_outcome='new',
        )
        db.add(row)
        db.flush()

    prev_attempts = int(row.attempts or 0)
    prev_theta = float(row.theta if row.theta is not None else THETA_DEFAULT)
    new_theta, _expected_p, _k_used = update_shifted_logistic_theta(
        theta=prev_theta,
        difficulty_rating=diff_rating,
        question_format=question_format,
        is_correct=bool(is_correct),
        attempts_before=prev_attempts,
        response_ms=resp_ms,
        hint_count=hints,
    )

    # Tích hợp đường cong quên DSR + nâng nhớ cục bộ 0.94 ở vách điểm 3/4 -> 4/4 Phần II
    desired_ret = DEFAULT_DESIRED_RETENTION
    part2_opt: dict[str, Any] | None = None
    if isinstance(part2_sub_items, list) and len(part2_sub_items) == 4:
        part2_opt = optimize_qd764_part2_subitems(part2_sub_items)
        if part2_opt.get('cliffBoostActive'):
            desired_ret = CLIFF_DESIRED_RETENTION
        row.sub_items_json = json.dumps(part2_opt.get('subItems') or [], ensure_ascii=False)

    updated_prev = _as_utc(row.updated_at) or eff_now
    elapsed_days = 0.0 if is_new else max(0.0, (eff_now - updated_prev).total_seconds() / 86400.0)
    rating = _fsrs_rating_from_attempt(is_correct=bool(is_correct), hint_count=hints, response_ms=resp_ms)
    sched = review_fsrs6_card(
        rating=rating,
        elapsed_days=elapsed_days,
        prev_stability=(None if is_new else float(row.fsrs_stability or 1.0)),
        prev_difficulty=(None if is_new else float(row.fsrs_difficulty or 5.0)),
        prev_reps=(0 if is_new else int(row.fsrs_reps or 0)),
        prev_lapses=(0 if is_new else int(row.fsrs_lapses or 0)),
        desired_retention=desired_ret,
    )
    st = sched['state']
    next_days = int(sched['nextIntervalDays'])

    row.theta = new_theta
    row.attempts = prev_attempts + 1
    row.correct_count = int(row.correct_count or 0) + (1 if is_correct else 0)
    if resp_ms is not None and resp_ms > 0:
        prev_avg = int(row.avg_response_ms or 0)
        row.avg_response_ms = int(round((prev_avg * prev_attempts + resp_ms) / (prev_attempts + 1))) if prev_attempts > 0 else resp_ms
    row.total_hints = int(row.total_hints or 0) + hints
    row.fsrs_stability = float(st['stability'])
    row.fsrs_difficulty = float(st['difficulty'])
    row.fsrs_reps = int(st['reps'])
    row.fsrs_lapses = int(st['lapses'])
    row.desired_retention = float(desired_ret)
    row.next_review_at = eff_now + timedelta(days=next_days)
    row.last_outcome = 'correct' if is_correct else 'incorrect'
    row.updated_at = eff_now

    db.commit()
    db.refresh(row)

    topic_doc = _serialize_topic_row(row, now_utc=eff_now)
    pct = topic_doc['masteryPercent']
    tier, tier_label = theta_to_challenge_tier(row.theta)
    hint_mode, hint_label = linh_hint_mode_for_mastery(pct)
    pace_tip, drink_vi = khoi_pace_and_drink_vi(
        local_hour=local_hour,
        avg_response_ms=int(row.avg_response_ms or 0),
        mastery_percent=pct,
        recent_miss=(not is_correct),
    )
    boss_rec = _pick_boss_recommendation(subject_code=subj, topic_summaries=[topic_doc])
    return {
        'subjectCode': subj,
        'topicCode': topic,
        'masteryPercent': pct,
        'masteryBandVi': topic_doc['masteryBandVi'],
        'challengeTier': tier,
        'challengeLabelVi': tier_label,
        'nextIntervalDays': next_days,
        'desiredRetention': round(float(desired_ret), 2),
        'cliffBoostActive': bool(desired_ret >= 0.93),
        'bossRecommendation': boss_rec,
        'linhHintMode': hint_mode,
        'linhHintLabelVi': hint_label,
        'khoiPaceTipVi': pace_tip,
        'suggestedDrinkVi': drink_vi,
        'topic': topic_doc,
        'part2Optimization': {
            'cliffBoostActive': bool(part2_opt['cliffBoostActive']),
            'expectedScore': part2_opt['expectedScoreQd764'],
            'noteVi': part2_opt['noteVi'],
        } if part2_opt is not None else None,
    }


def get_adaptive_profile(
    db: Session,
    *,
    user_id: str,
    subject_code: str = 'TOAN',
    local_hour: int | None = None,
    now_utc: datetime | None = None,
) -> dict[str, Any]:
    ensure_adaptive_table(db)
    subj = _canonical_subject(subject_code)
    eff_now = _as_utc(now_utc) or _utc_now()
    rows = list(
        db.scalars(
            select(AdaptiveTopicMastery)
            .where(
                AdaptiveTopicMastery.user_id == str(user_id),
                AdaptiveTopicMastery.subject_code == subj,
            )
            .order_by(AdaptiveTopicMastery.updated_at.desc())
        )
    )
    topic_docs = [_serialize_topic_row(r, now_utc=eff_now) for r in rows]
    if rows:
        avg_theta = sum(float(r.theta or THETA_DEFAULT) for r in rows) / len(rows)
        avg_resp = int(round(sum(int(r.avg_response_ms or 0) for r in rows) / len(rows)))
        recent_miss = rows[0].last_outcome == 'incorrect'
    else:
        avg_theta = THETA_DEFAULT
        avg_resp = 0
        recent_miss = False

    overall_pct = theta_to_mastery_percent(avg_theta)
    band = mastery_band_vi(overall_pct)
    tier, tier_label = theta_to_challenge_tier(avg_theta)
    hint_mode, hint_label = linh_hint_mode_for_mastery(overall_pct)
    pace_tip, drink_vi = khoi_pace_and_drink_vi(
        local_hour=local_hour,
        avg_response_ms=avg_resp,
        mastery_percent=overall_pct,
        recent_miss=recent_miss,
    )
    boss_rec = _pick_boss_recommendation(subject_code=subj, topic_summaries=topic_docs)
    return {
        'subjectCode': subj,
        'masteryPercent': overall_pct,
        'overallMasteryPercent': overall_pct,
        'masteryBandVi': band,
        'challengeTier': tier,
        'challengeLabelVi': tier_label,
        'topics': topic_docs,
        'bossRecommendation': boss_rec,
        'linhHintMode': hint_mode,
        'linhHintLabelVi': hint_label,
        'khoiPaceTipVi': pace_tip,
        'suggestedDrinkVi': drink_vi,
    }


def get_adaptive_recommendation(
    db: Session,
    *,
    user_id: str,
    subject_code: str = 'TOAN',
    local_hour: int | None = None,
    now_utc: datetime | None = None,
) -> dict[str, Any]:
    prof = get_adaptive_profile(
        db,
        user_id=user_id,
        subject_code=subject_code,
        local_hour=local_hour,
        now_utc=now_utc,
    )
    return {
        'subjectCode': prof['subjectCode'],
        'masteryPercent': prof['masteryPercent'],
        'masteryBandVi': prof['masteryBandVi'],
        'challengeTier': prof['challengeTier'],
        'challengeLabelVi': prof['challengeLabelVi'],
        'bossRecommendation': prof['bossRecommendation'],
        'linhHintMode': prof['linhHintMode'],
        'linhHintLabelVi': prof['linhHintLabelVi'],
        'khoiPaceTipVi': prof['khoiPaceTipVi'],
        'suggestedDrinkVi': prof['suggestedDrinkVi'],
    }
