"""FSRS-6 DSR Memory Scheduler & QĐ 764 Part II Sub-Item Optimizer (U1).

Cơ sở khoa học:
- Mô hình 3 biến DSR (Difficulty, Stability, Retrievability) theo đường cong quên hàm lũy thừa FSRS-6:
    R(t, S) = (1 + factor * t / S) ** (-w20),  factor = 0.9 ** (-1 / w20) - 1
- Bộ 21 tham số mặc định (open-spaced-repetition FSRS-6 defaults).
  LƯU Ý TRUNG THỰC: khi học sinh dưới vài trăm đến ~1.000 lượt ôn phải dùng tham số mặc định này;
  hiệu suất giảm 20–30% lượt ôn chỉ từ mô phỏng benchmark, chưa phải RCT độc lập.
- Điểm đột phá riêng cho Việt Nam (QĐ 764/QĐ-BGDĐT — Phần II Đúng/Sai 4 ý a/b/c/d):
  Biểu điểm phi tuyến: {0→0.00, 1→0.10, 2→0.25, 3→0.50, 4→1.00}.
  Kỳ vọng đoán ngẫu nhiên 4 ý B(4; 0.5) = 0.30625 điểm.
  Khi học sinh đang nắm chắc 3/4 ý (vách điểm +0.50 điểm cho ý thứ 4 cuối cùng),
  chỉ nâng `desired_retention` CỤC BỘ lên 0.94 (trong dải 0.93–0.95) cho ý yếu đó để không phình khối lượng ôn.
"""

from __future__ import annotations

from dataclasses import dataclass
import math
from typing import Any

# Bộ 21 tham số mặc định FSRS-6 (w[0]..w[20])
FSRS6_DEFAULT_WEIGHTS: tuple[float, ...] = (
    0.212, 1.2931, 2.3065, 8.2956,
    6.4133, 0.8334, 3.0194, 0.001,
    1.8722, 0.1666, 0.796, 1.4835,
    0.0614, 0.2629, 1.6483, 0.6014,
    1.8729, 0.5425, 0.0912, 0.0658,
    0.1542,
)

QD764_PART2_SCORE_TABLE: dict[int, float] = {
    0: 0.00,
    1: 0.10,
    2: 0.25,
    3: 0.50,
    4: 1.00,
}

# E[score | random 50/50 guessing across 4 statements] = sum(C(4,k) * 0.5^4 * score[k])
QD764_RANDOM_EV_4_ITEMS: float = (
    1 * 0.00 + 4 * 0.10 + 6 * 0.25 + 4 * 0.50 + 1 * 1.00
) / 16.0  # 0.30625

DEFAULT_DESIRED_RETENTION: float = 0.90
CLIFF_DESIRED_RETENTION: float = 0.94  # dải khuyến nghị 0.93–0.95 chỉ cho tiểu ý quyết định 3/4 -> 4/4


def _clamp(val: float, lo: float, hi: float) -> float:
    return max(lo, min(hi, float(val)))


def forgetting_factor(w20: float = FSRS6_DEFAULT_WEIGHTS[20]) -> float:
    decay = max(0.05, float(w20))
    return (0.9 ** (-1.0 / decay)) - 1.0


def retrievability(elapsed_days: float, stability_days: float, *, w: tuple[float, ...] = FSRS6_DEFAULT_WEIGHTS) -> float:
    """Xác suất gợi nhớ R(t, S) theo đường cong quên FSRS-6."""
    t = max(0.0, float(elapsed_days))
    s = max(0.01, float(stability_days))
    decay = max(0.05, float(w[20]))
    fac = forgetting_factor(decay)
    return _clamp((1.0 + fac * (t / s)) ** (-decay), 0.0, 1.0)


def next_interval_days(
    stability_days: float,
    desired_retention: float = DEFAULT_DESIRED_RETENTION,
    *,
    w: tuple[float, ...] = FSRS6_DEFAULT_WEIGHTS,
    min_days: int = 1,
    max_days: int = 365,
) -> int:
    """Khoảng cách ôn tối ưu (ngày) để R(t, S) chạm đúng `desired_retention`."""
    s = max(0.01, float(stability_days))
    r_target = _clamp(desired_retention, 0.70, 0.98)
    decay = max(0.05, float(w[20]))
    fac = forgetting_factor(decay)
    raw_t = (s / fac) * ((r_target ** (-1.0 / decay)) - 1.0)
    return int(max(min_days, min(max_days, round(raw_t))))


def _init_difficulty(rating: int, w: tuple[float, ...]) -> float:
    raw = w[4] - math.exp(w[5] * (rating - 1)) + 1.0
    return _clamp(raw, 1.0, 10.0)


def _init_stability(rating: int, w: tuple[float, ...]) -> float:
    return max(0.1, float(w[max(0, min(3, rating - 1))]))


def _update_difficulty(d: float, rating: int, w: tuple[float, ...]) -> float:
    delta = -w[6] * (rating - 3)
    d_prime = d + delta * ((10.0 - d) / 9.0)
    d0_good = _init_difficulty(4, w)
    next_d = w[7] * d0_good + (1.0 - w[7]) * d_prime
    return _clamp(next_d, 1.0, 10.0)


@dataclass(frozen=True)
class Fsrs6CardState:
    stability: float
    difficulty: float
    reps: int = 0
    lapses: int = 0

    def to_dict(self) -> dict[str, Any]:
        return {
            'stability': round(self.stability, 4),
            'difficulty': round(self.difficulty, 4),
            'reps': self.reps,
            'lapses': self.lapses,
        }


def review_fsrs6_card(
    *,
    rating: int,
    elapsed_days: float = 0.0,
    prev_stability: float | None = None,
    prev_difficulty: float | None = None,
    prev_reps: int = 0,
    prev_lapses: int = 0,
    desired_retention: float = DEFAULT_DESIRED_RETENTION,
    w: tuple[float, ...] = FSRS6_DEFAULT_WEIGHTS,
) -> dict[str, Any]:
    """Cập nhật trạng thái DSR sau một lượt ôn (rating: 1=Quên, 2=Khó, 3=Ổn, 4=Dễ)."""
    r_grade = int(rating)
    if r_grade not in (1, 2, 3, 4):
        raise ValueError('rating phải nằm trong {1: Quên, 2: Khó, 3: Ổn, 4: Dễ}.')

    r_target = _clamp(desired_retention, 0.70, 0.98)

    if prev_stability is None or prev_difficulty is None or prev_reps <= 0:
        new_s = _init_stability(r_grade, w)
        new_d = _init_difficulty(r_grade, w)
        new_r = 1.0
        new_reps = 1
        new_lapses = 1 if r_grade == 1 else 0
    else:
        s_old = max(0.05, float(prev_stability))
        d_old = _clamp(prev_difficulty, 1.0, 10.0)
        new_r = retrievability(elapsed_days, s_old, w=w)
        new_d = _update_difficulty(d_old, r_grade, w)
        new_reps = int(prev_reps) + 1
        new_lapses = int(prev_lapses) + (1 if r_grade == 1 else 0)

        if elapsed_days < 1.0:
            # Ôn ngắn trong ngày
            new_s = max(0.1, s_old * math.exp(w[17] * (r_grade - 3 + w[18])) * (s_old ** (-w[19])))
        elif r_grade == 1:
            # Quên -> stability tụt theo công thức lapse FSRS
            new_s = max(
                0.1,
                w[11]
                * (new_d ** (-w[12]))
                * (((s_old + 1.0) ** w[13]) - 1.0)
                * math.exp(w[14] * (1.0 - new_r)),
            )
        else:
            hard_penalty = w[15] if r_grade == 2 else 1.0
            easy_bonus = w[16] if r_grade == 4 else 1.0
            growth = (
                math.exp(w[8])
                * (11.0 - new_d)
                * (s_old ** (-w[9]))
                * (math.exp(w[10] * (1.0 - new_r)) - 1.0)
                * hard_penalty
                * easy_bonus
            )
            new_s = max(0.1, s_old * (1.0 + growth))

    interval = 1 if r_grade == 1 else next_interval_days(new_s, r_target, w=w)
    return {
        'state': Fsrs6CardState(
            stability=new_s,
            difficulty=new_d,
            reps=new_reps,
            lapses=new_lapses,
        ).to_dict(),
        'retrievabilityBefore': round(new_r, 4),
        'desiredRetention': round(r_target, 3),
        'nextIntervalDays': interval,
        'usingDefaultWeights': True,
    }


def optimize_qd764_part2_subitems(
    sub_items: list[dict[str, Any]],
    *,
    w: tuple[float, ...] = FSRS6_DEFAULT_WEIGHTS,
) -> dict[str, Any]:
    """Tối ưu ôn tập cấp tiểu ý (a/b/c/d) cho câu Phần II Đúng/Sai 4 ý QĐ 764.

    Mỗi phần tử trong `sub_items` gồm: `key` ('a'|'b'|'c'|'d'), `stability`, `elapsedDays`.
    Trả về:
    - Xác suất gợi nhớ R từng ý và kỳ vọng điểm QĐ 764 chính xác (Poisson-binomial 4 ý).
    - Nếu học sinh có đúng 3/4 ý chắc (`R >= 0.80`) và 1 ý yếu (`R < 0.80`),
      kích hoạt `cliffBoostActive=True` và nâng `desiredRetention` CỤC BỘ lên `0.94` chỉ cho ý yếu đó.
    """
    if len(sub_items) != 4:
        raise ValueError('Câu Phần II QĐ 764 phải có đúng 4 tiểu ý (a, b, c, d).')

    items_out: list[dict[str, Any]] = []
    probs: list[float] = []
    for raw in sub_items:
        key = str(raw.get('key') or '').strip().lower() or '?'
        stab = max(0.05, float(raw.get('stability', 1.0)))
        elapsed = max(0.0, float(raw.get('elapsedDays', 0.0)))
        r_now = retrievability(elapsed, stab, w=w)
        probs.append(r_now)
        items_out.append({
            'key': key,
            'stability': round(stab, 3),
            'elapsedDays': round(elapsed, 2),
            'retrievability': round(r_now, 4),
            'desiredRetention': DEFAULT_DESIRED_RETENTION,
            'cliffBoost': False,
        })

    # Phân phối chính xác số ý đúng K ∈ {0..4} (quy hoạch động Poisson-binomial)
    dist = [1.0, 0.0, 0.0, 0.0, 0.0]
    for p in probs:
        next_d = [0.0] * 5
        for k in range(5):
            next_d[k] += dist[k] * (1.0 - p)
            if k + 1 <= 4:
                next_d[k + 1] += dist[k] * p
        dist = next_d

    expected_score = sum(dist[k] * QD764_PART2_SCORE_TABLE[k] for k in range(5))

    strong_count = sum(1 for p in probs if p >= 0.80)
    cliff_boost_active = strong_count == 3

    for entry in items_out:
        if cliff_boost_active and entry['retrievability'] < 0.80:
            entry['desiredRetention'] = CLIFF_DESIRED_RETENTION
            entry['cliffBoost'] = True
        entry['recommendedIntervalDays'] = next_interval_days(
            entry['stability'],
            entry['desiredRetention'],
            w=w,
        )

    # Xếp ý yếu nhất lên đầu để ưu tiên ôn trước
    prioritized = sorted(items_out, key=lambda x: (x['retrievability'], x['key']))
    fourth_item_ev_gain = 0.0
    if cliff_boost_active:
        # Chênh lệch giữa chắc chắn 4/4 (1.00) và đoán 50/50 ý thứ 4 (0.5*0.50 + 0.5*1.00 = 0.75) = +0.25 điểm
        fourth_item_ev_gain = 0.25

    return {
        'subItems': prioritized,
        'expectedScoreQd764': round(expected_score, 4),
        'randomGuessBaselineEv': round(QD764_RANDOM_EV_4_ITEMS, 5),
        'scoreDistribution': {str(k): round(dist[k], 4) for k in range(5)},
        'cliffBoostActive': cliff_boost_active,
        'fourthItemCertaintyEvGain': fourth_item_ev_gain,
        'noteVi': (
            'Phát hiện vùng vách điểm 3/4 → 4/4 (+0,50đ): chỉ nâng mức nhớ mục tiêu lên 94% cho đúng 1 ý yếu.'
            if cliff_boost_active
            else 'Giữ mức nhớ mục tiêu chuẩn 90% cho từng tiểu ý để cân bằng khối lượng ôn.'
        ),
        'usingDefaultWeights': True,
    }
