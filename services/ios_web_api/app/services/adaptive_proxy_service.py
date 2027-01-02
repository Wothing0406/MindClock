"""Standalone Adaptive Bridge cho `services/ios_web_api` (T222).

Cài đặt Shifted-Logistic Elo + FSRS-6 DSR lưu bền trên bảng `adaptive_topic_states`
để Web PWA luôn có độ vững kiến thức thật kể cả khi chạy độc lập không qua `services/api`.

Tất cả nhãn trả về UI học sinh hoàn toàn bằng tiếng Việt đời thường, KHÔNG lộ từ kỹ thuật.
"""

from __future__ import annotations

from datetime import datetime, timedelta, timezone
import math
from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.db import User
from app.models import AdaptiveTopicState

VN_TZ = timezone(timedelta(hours=7))

# Dải năng lực học sinh (nội bộ)
THETA_MIN = 600.0
THETA_MAX = 2200.0
THETA_DEFAULT = 1000.0

# Xác suất đoán ngẫu nhiên theo dạng câu hỏi
GUESS_FACTOR_BY_FORMAT: dict[str, float] = {
    'MCQ_4': 0.25,
    'MULTIPLE_CHOICE': 0.25,
    'SINGLE_CHOICE': 0.25,
    'TRUE_FALSE': 0.50,
    'TRUE_FALSE_4': 0.50,
    'SHORT_ANSWER': 0.0,
    'SHORT_TEXT': 0.0,
    'ESSAY': 0.0,
}

# 21 tham số mặc định FSRS-6 (khớp `services/api/app/services/fsrs6_scheduler.py`)
FSRS6_DEFAULT_WEIGHTS: tuple[float, ...] = (
    0.212, 1.2931, 2.3065, 8.2956,
    6.4133, 0.8334, 3.0194, 0.001,
    1.8722, 0.1666, 0.796, 1.4835,
    0.0614, 0.2629, 1.6483, 0.6014,
    1.8729, 0.5425, 0.0912, 0.0658,
    0.1542,
)

DEFAULT_DESIRED_RETENTION = 0.90
CLIFF_DESIRED_RETENTION = 0.94

SUBJECT_LABELS_VI: dict[str, str] = {
    'TOAN': 'Toán',
    'VAT_LY': 'Vật lí',
    'HOA_HOC': 'Hóa học',
    'SINH_HOC': 'Sinh học',
    'NGU_VAN': 'Ngữ văn',
    'TIENG_ANH': 'Tiếng Anh',
    'LICH_SU': 'Lịch sử',
    'DIA_LY': 'Địa lí',
    'GDKT_PL': 'GDKT & PL',
    'TIN_HOC': 'Tin học',
    'CONG_NGHE_CN': 'Công nghệ Công nghiệp',
    'CONG_NGHE_NN': 'Công nghệ Nông nghiệp',
    'DGNL': 'Đánh giá năng lực',
}


def _clamp(val: float, lo: float, hi: float) -> float:
    return max(lo, min(hi, float(val)))


def _forgetting_factor(w20: float = FSRS6_DEFAULT_WEIGHTS[20]) -> float:
    decay = max(0.05, float(w20))
    return (0.9 ** (-1.0 / decay)) - 1.0


def fsrs6_retrievability(elapsed_days: float, stability_days: float) -> float:
    """Tính xác suất gợi nhớ R(t, S) theo đường cong quên hàm lũy thừa FSRS-6."""
    t = max(0.0, float(elapsed_days))
    s = max(0.01, float(stability_days))
    decay = max(0.05, FSRS6_DEFAULT_WEIGHTS[20])
    fac = _forgetting_factor(decay)
    return _clamp((1.0 + fac * (t / s)) ** (-decay), 0.0, 1.0)


def fsrs6_next_interval_days(stability_days: float, desired_retention: float = DEFAULT_DESIRED_RETENTION) -> int:
    s = max(0.01, float(stability_days))
    r_target = _clamp(desired_retention, 0.70, 0.98)
    decay = max(0.05, FSRS6_DEFAULT_WEIGHTS[20])
    fac = _forgetting_factor(decay)
    raw_t = (s / fac) * ((r_target ** (-1.0 / decay)) - 1.0)
    return int(max(1, min(365, round(raw_t))))


def _fsrs6_init_difficulty(rating: int) -> float:
    w = FSRS6_DEFAULT_WEIGHTS
    return _clamp(w[4] - math.exp(w[5] * (rating - 1)) + 1.0, 1.0, 10.0)


def _fsrs6_init_stability(rating: int) -> float:
    w = FSRS6_DEFAULT_WEIGHTS
    return max(0.1, float(w[max(0, min(3, rating - 1))]))


def _fsrs6_update_dsr(
    *,
    rating: int,
    elapsed_days: float,
    prev_stability: float,
    prev_difficulty: float,
    prev_reps: int,
    prev_lapses: int,
    desired_retention: float,
) -> tuple[float, float, int, int, float, int]:
    w = FSRS6_DEFAULT_WEIGHTS
    if prev_reps <= 0:
        new_s = _fsrs6_init_stability(rating)
        new_d = _fsrs6_init_difficulty(rating)
        r_before = 1.0
        new_reps = 1
        new_lapses = 1 if rating == 1 else 0
    else:
        s_old = max(0.05, prev_stability)
        d_old = _clamp(prev_difficulty, 1.0, 10.0)
        r_before = fsrs6_retrievability(elapsed_days, s_old)
        delta = -w[6] * (rating - 3)
        d_prime = d_old + delta * ((10.0 - d_old) / 9.0)
        new_d = _clamp(w[7] * _fsrs6_init_difficulty(4) + (1.0 - w[7]) * d_prime, 1.0, 10.0)
        new_reps = prev_reps + 1
        new_lapses = prev_lapses + (1 if rating == 1 else 0)
        if elapsed_days < 1.0:
            new_s = max(0.1, s_old * math.exp(w[17] * (rating - 3 + w[18])) * (s_old ** (-w[19])))
        elif rating == 1:
            new_s = max(
                0.1,
                w[11]
                * (new_d ** (-w[12]))
                * (((s_old + 1.0) ** w[13]) - 1.0)
                * math.exp(w[14] * (1.0 - r_before)),
            )
        else:
            hard_penalty = w[15] if rating == 2 else 1.0
            easy_bonus = w[16] if rating == 4 else 1.0
            growth = (
                math.exp(w[8])
                * (11.0 - new_d)
                * (s_old ** (-w[9]))
                * (math.exp(w[10] * (1.0 - r_before)) - 1.0)
                * hard_penalty
                * easy_bonus
            )
            new_s = max(0.1, s_old * (1.0 + growth))

    next_days = 1 if rating == 1 else fsrs6_next_interval_days(new_s, desired_retention)
    return new_s, new_d, new_reps, new_lapses, r_before, next_days


def shifted_logistic_probability(theta: float, difficulty: float, question_format: str) -> float:
    """Tính xác suất đúng P = g + (1-g) / (1 + 10^((D - theta) / 400))."""
    fmt = (question_format or 'MCQ_4').strip().upper()
    g = GUESS_FACTOR_BY_FORMAT.get(fmt, 0.25)
    exponent = _clamp((float(difficulty) - float(theta)) / 400.0, -12.0, 12.0)
    return g + (1.0 - g) / (1.0 + (10.0 ** exponent))


def update_shifted_logistic_theta(
    *,
    theta: float,
    difficulty: float,
    is_correct: bool,
    question_format: str,
    response_ms: int = 12000,
    hint_count: int = 0,
    attempts_so_far: int = 0,
) -> tuple[float, float, float]:
    """Cập nhật năng lực nội bộ theta trong [600, 2200] với K thích nghi theo thời gian & gợi ý."""
    expected = shifted_logistic_probability(theta, difficulty, question_format)
    actual = 1.0 if is_correct else 0.0

    # K cơ bản cao hơn cho người mới ít dữ liệu để bắt nhịp nhanh
    base_k = 44.0 if attempts_so_far < 8 else (32.0 if attempts_so_far < 24 else 24.0)
    if hint_count > 0:
        hint_scale = max(0.45, 1.0 - 0.15 * min(3, hint_count))
    else:
        hint_scale = 1.0

    # Trả lời nhanh chắc chắn tăng tốc nhẹ; trả lời quá chậm giảm biên độ nhảy
    if response_ms <= 6000 and is_correct:
        speed_scale = 1.12
    elif response_ms >= 60000:
        speed_scale = 0.85
    else:
        speed_scale = 1.0

    k_eff = base_k * hint_scale * speed_scale
    next_theta = _clamp(theta + k_eff * (actual - expected), THETA_MIN, THETA_MAX)
    return next_theta, expected, k_eff


def theta_to_mastery_percent(theta: float) -> int:
    pct = ((float(theta) - THETA_MIN) / (THETA_MAX - THETA_MIN)) * 100.0
    return int(round(_clamp(pct, 0.0, 100.0)))


def mastery_band_vi(mastery_percent: int) -> str:
    if mastery_percent < 35:
        return 'Cần củng cố'
    if mastery_percent < 60:
        return 'Đang lên tay'
    if mastery_percent < 82:
        return 'Vững kiến thức'
    return 'Làm chủ'


def challenge_tier_from_percent(mastery_percent: int) -> tuple[int, str]:
    if mastery_percent < 35:
        return 1, 'Khởi động'
    if mastery_percent < 60:
        return 2, 'Vừa sức'
    if mastery_percent < 82:
        return 3, 'Nâng cao'
    return 4, 'Chinh phục'


def linh_hint_mode_from_percent(mastery_percent: int) -> str:
    if mastery_percent < 40:
        return 'step_by_step'
    if mastery_percent < 72:
        return 'guided_nudge'
    return 'concise_check'


def _is_late_evening(local_hour: int | None) -> bool:
    h = datetime.now(VN_TZ).hour if local_hour is None else int(local_hour) % 24
    return h >= 20 or h < 5


def _build_khoi_pace_and_drink(
    *,
    local_hour: int | None,
    mastery_percent: int,
    weak_count: int,
) -> tuple[str, str]:
    eff_hour = datetime.now(VN_TZ).hour if local_hour is None else int(local_hour) % 24
    if _is_late_evening(eff_hour):
        drink = 'Trà hoa cúc ấm' if eff_hour >= 21 or eff_hour < 5 else 'Sữa ấm ít đường'
        tip = (
            'Đã sau 20:00 rồi, học nhẹ 15–20 phút phần hay nhầm rồi chuẩn bị nghỉ ngơi sớm để sáng mai tỉnh táo nhé.'
            if weak_count > 0
            else 'Buổi tối giữ nhịp nhẹ nhàng thôi bạn ơi, ôn lại 1 ý nhỏ rồi ngủ đúng giờ nha.'
        )
        return tip, drink

    if eff_hour < 11:
        drink = 'Nước lọc mát pha lát chanh'
        tip = 'Buổi sáng đầu óc còn thoáng, ưu tiên làm trước 3 câu trọng tâm rồi giải lao 5 phút nhé.'
    elif eff_hour < 16:
        drink = 'Trà đào cam sả ít ngọt'
        tip = (
            'Nhịp chiều dễ chùng, thử chia chặng 25 phút học và 5 phút vươn vai để giữ độ chắc.'
            if mastery_percent < 60
            else 'Phong độ đang ổn định lắm, giữ nhịp đều tay và thêm 1 câu vận dụng nhé.'
        )
    else:
        drink = 'Trà gạo lứt rang ấm'
        tip = 'Gần cuối ngày rồi, làm gọn một lượt ngắn chốt lại kiến thức vừa học là đủ.'
    return tip, drink


class AdaptiveProxyService:
    """Cầu nối thích nghi chạy trực tiếp trên SQLAlchemy `adaptive_topic_states`."""

    def __init__(self, db: Session) -> None:
        self.db = db

    def record_attempt(
        self,
        user: User,
        *,
        subject_code: str,
        topic_code: str,
        topic_label_vi: str = '',
        is_correct: bool,
        question_difficulty: float = 1000.0,
        question_format: str = 'MCQ_4',
        response_ms: int = 12000,
        hint_count: int = 0,
        elapsed_days: float | None = None,
        sub_item_strong_count: int = 0,
        local_hour: int | None = None,
    ) -> dict[str, Any]:
        subj = (subject_code or 'TOAN').strip().upper()[:32]
        topic = (topic_code or 'tong_hop').strip().lower()[:96]
        label = (topic_label_vi or topic.replace('_', ' ').title()).strip()[:160]
        now_utc = datetime.now(timezone.utc)

        row = self.db.get(AdaptiveTopicState, (user.id, subj, topic))
        if row is None:
            row = AdaptiveTopicState(
                user_id=user.id,
                subject_code=subj,
                topic_code=topic,
                topic_label_vi=label,
                theta=THETA_DEFAULT,
                attempts=0,
                correct_count=0,
                wrong_count=0,
                total_hints=0,
                avg_response_ms=0.0,
                last_difficulty=float(question_difficulty),
                stability=1.0,
                difficulty_fsrs=5.0,
                reps=0,
                lapses=0,
                last_reviewed_at=None,
                next_review_at=None,
            )
            self.db.add(row)
        elif topic_label_vi.strip():
            row.topic_label_vi = label

        if elapsed_days is not None:
            eff_elapsed = max(0.0, float(elapsed_days))
        elif row.last_reviewed_at is not None:
            prev_dt = row.last_reviewed_at
            if prev_dt.tzinfo is None:
                prev_dt = prev_dt.replace(tzinfo=timezone.utc)
            eff_elapsed = max(0.0, (now_utc - prev_dt).total_seconds() / 86400.0)
        else:
            eff_elapsed = 0.0

        prev_theta = float(row.theta)
        next_theta, expected_p, _k_eff = update_shifted_logistic_theta(
            theta=prev_theta,
            difficulty=float(question_difficulty),
            is_correct=bool(is_correct),
            question_format=question_format,
            response_ms=max(500, int(response_ms)),
            hint_count=max(0, int(hint_count)),
            attempts_so_far=int(row.attempts),
        )

        # Suy ra mức đánh giá trí nhớ (1=Quên, 2=Khó, 3=Ổn, 4=Dễ)
        if not is_correct:
            rating = 1
        elif hint_count >= 2 or response_ms >= 45000:
            rating = 2
        elif hint_count == 0 and response_ms <= 12000:
            rating = 4
        else:
            rating = 3

        desired_r = CLIFF_DESIRED_RETENTION if int(sub_item_strong_count) == 3 else DEFAULT_DESIRED_RETENTION
        new_s, new_d, new_reps, new_lapses, r_before, next_days = _fsrs6_update_dsr(
            rating=rating,
            elapsed_days=eff_elapsed,
            prev_stability=float(row.stability),
            prev_difficulty=float(row.difficulty_fsrs),
            prev_reps=int(row.reps),
            prev_lapses=int(row.lapses),
            desired_retention=desired_r,
        )

        total_prev = int(row.attempts)
        row.attempts = total_prev + 1
        if is_correct:
            row.correct_count = int(row.correct_count) + 1
        else:
            row.wrong_count = int(row.wrong_count) + 1
        row.total_hints = int(row.total_hints) + max(0, int(hint_count))
        row.avg_response_ms = (
            (float(row.avg_response_ms) * total_prev + max(500, int(response_ms))) / (total_prev + 1)
        )
        row.theta = round(next_theta, 2)
        row.last_difficulty = float(question_difficulty)
        row.stability = round(new_s, 4)
        row.difficulty_fsrs = round(new_d, 4)
        row.reps = new_reps
        row.lapses = new_lapses
        row.last_reviewed_at = now_utc
        row.next_review_at = now_utc + timedelta(days=next_days)

        self.db.commit()
        self.db.refresh(row)

        mastery_pct = theta_to_mastery_percent(next_theta)
        tier, tier_label = challenge_tier_from_percent(mastery_pct)
        profile = self.get_profile(user, subject_code=subj, local_hour=local_hour)
        return {
            'recorded': True,
            'subjectCode': subj,
            'topicCode': topic,
            'topicLabelVi': row.topic_label_vi,
            'masteryPercent': mastery_pct,
            'masteryBandVi': mastery_band_vi(mastery_pct),
            'challengeTier': tier,
            'challengeLabelVi': tier_label,
            'expectedSuccessRate': round(expected_p, 4),
            'retrievabilityBefore': round(r_before, 4),
            'nextReviewDays': next_days,
            'nextReviewAt': row.next_review_at.isoformat() if row.next_review_at else None,
            'profile': profile,
        }

    def get_profile(
        self,
        user: User,
        *,
        subject_code: str = 'TOAN',
        local_hour: int | None = None,
    ) -> dict[str, Any]:
        subj = (subject_code or 'TOAN').strip().upper()[:32]
        subj_label = SUBJECT_LABELS_VI.get(subj, subj)
        now_utc = datetime.now(timezone.utc)

        rows = list(
            self.db.scalars(
                select(AdaptiveTopicState)
                .where(
                    AdaptiveTopicState.user_id == user.id,
                    AdaptiveTopicState.subject_code == subj,
                )
                .order_by(AdaptiveTopicState.theta.asc(), AdaptiveTopicState.updated_at.desc())
            ).all()
        )

        topics_out: list[dict[str, Any]] = []
        weakest: dict[str, Any] | None = None
        for r in rows:
            prev_dt = r.last_reviewed_at
            if prev_dt is not None:
                if prev_dt.tzinfo is None:
                    prev_dt = prev_dt.replace(tzinfo=timezone.utc)
                elapsed = max(0.0, (now_utc - prev_dt).total_seconds() / 86400.0)
            else:
                elapsed = 0.0
            r_now = fsrs6_retrievability(elapsed, float(r.stability)) if r.reps > 0 else 1.0
            m_pct = theta_to_mastery_percent(float(r.theta))
            t_tier, t_label = challenge_tier_from_percent(m_pct)
            entry = {
                'topicCode': r.topic_code,
                'topicLabelVi': r.topic_label_vi,
                'masteryPercent': m_pct,
                'masteryBandVi': mastery_band_vi(m_pct),
                'challengeTier': t_tier,
                'challengeLabelVi': t_label,
                'attempts': int(r.attempts),
                'correctCount': int(r.correct_count),
                'wrongCount': int(r.wrong_count),
                'retentionPercent': int(round(r_now * 100.0)),
                'nextReviewAt': r.next_review_at.isoformat() if r.next_review_at else None,
            }
            topics_out.append(entry)

        if rows:
            avg_theta = sum(float(r.theta) for r in rows) / len(rows)
            overall_pct = theta_to_mastery_percent(avg_theta)
            weakest = min(topics_out, key=lambda x: (x['masteryPercent'], x['retentionPercent']))
        else:
            overall_pct = theta_to_mastery_percent(THETA_DEFAULT)

        tier, tier_label = challenge_tier_from_percent(overall_pct)
        weak_topics = [t for t in topics_out if t['masteryPercent'] < 55]

        if weakest is not None and (weakest['wrongCount'] > 0 or weakest['masteryPercent'] < 60):
            boss_rec = {
                'available': True,
                'npcNameVi': 'Minh',
                'subjectCode': subj,
                'topicCode': weakest['topicCode'],
                'topicLabelVi': weakest['topicLabelVi'],
                'titleVi': f'Gỡ điểm hổng {weakest["topicLabelVi"]}',
                'reasonVi': (
                    f'Sổ K.04 ghi nhận phần {weakest["topicLabelVi"]} đang ở mức '
                    f'{weakest["masteryPercent"]}%, nên ôn gọn ngay hôm nay.'
                ),
            }
        else:
            boss_rec = {
                'available': False,
                'npcNameVi': 'Minh',
                'subjectCode': subj,
                'topicCode': None,
                'topicLabelVi': f'Ôn tổng hợp {subj_label}',
                'titleVi': f'Giữ nhịp vững môn {subj_label}',
                'reasonVi': f'Sổ K.04 chưa thấy lỗ hổng lớn ở môn {subj_label}. Làm một lượt ngắn để giữ độ chắc nhé.',
            }

        khoi_tip, drink_vi = _build_khoi_pace_and_drink(
            local_hour=local_hour,
            mastery_percent=overall_pct,
            weak_count=len(weak_topics),
        )

        return {
            'subjectCode': subj,
            'subjectLabelVi': subj_label,
            'overallMasteryPercent': overall_pct,
            'masteryBandVi': mastery_band_vi(overall_pct),
            'challengeTier': tier,
            'challengeLabelVi': tier_label,
            'topics': topics_out,
            'bossRecommendation': boss_rec,
            'linhHintMode': linh_hint_mode_from_percent(overall_pct),
            'khoiPaceTipVi': khoi_tip,
            'suggestedDrinkVi': drink_vi,
        }
