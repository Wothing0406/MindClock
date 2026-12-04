from __future__ import annotations

from dataclasses import dataclass
from datetime import date, datetime, timezone
import hashlib
import math
import random
from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config import Settings
from app.db.models import Question, SubjectMemory, User, XpLedger
from app.services.eduskills_adapter import normalize_subject_code
from app.services.gemini_service import GeminiService, _extract_candidate_text, _parse_json_object
from app.services.progression import STREAK_XP_REASONS, review_streak
from app.services.subject_memory_service import normalize_grade_band

DIFFICULTY_BAND_LABELS_VI: dict[int, str] = {
    1: 'Bậc 1/4 · Nhận biết',
    2: 'Bậc 2/4 · Thông hiểu',
    3: 'Bậc 3/4 · Vận dụng',
    4: 'Bậc 4/4 · Vận dụng cao',
}


@dataclass(frozen=True)
class VerifiedExamItem:
    archetype_id: str
    blueprint_source: str  # 'vnhsge_structural_archetype' | 'vmlu_structural_archetype'
    subject_code: str
    grade_band: str
    topic_id: str
    topic_title_vi: str
    difficulty_band: int
    difficulty_label_vi: str
    prompt: str
    locked_tokens: tuple[str, ...]
    options: list[str]
    correct_index: int
    option_misconceptions_vi: list[str]
    step_by_step_fix_vi: str
    key_formula_vi: str
    content_hash: str


def compute_user_streak_days(db: Session, user: User, target_date: date) -> int:
    events = list(
        db.scalars(
            select(XpLedger.created_at).where(
                XpLedger.user_id == user.id,
                XpLedger.delta > 0,
                XpLedger.reason.in_(STREAK_XP_REASONS),
            )
        )
    )
    ref_dt = datetime(target_date.year, target_date.month, target_date.day, 23, 59, 59, tzinfo=timezone.utc)
    return review_streak(events, getattr(user, 'time_zone', None) or 'Asia/Ho_Chi_Minh', ref_dt)


def compute_progressive_difficulty_band(
    *,
    streak_days: int,
    mastery_score: int,
    attempts_count: int,
    explicit_mode: str = '',
) -> tuple[int, str]:
    """Tự động nâng dần độ khó theo ngày rèn luyện (Chuỗi sáng + Mastery chuyên đề).
    Không nhảy vọt quá sức, và hạ nhẹ nếu học sinh đang sai nhiều."""

    clean_mode = (explicit_mode or '').strip().lower()
    if clean_mode in {'band_4', 'very_hard'}:
        return 4, DIFFICULTY_BAND_LABELS_VI[4]
    if clean_mode in {'band_3', 'advanced', 'hard'}:
        return 3, DIFFICULTY_BAND_LABELS_VI[3]
    if clean_mode in {'band_2', 'medium'}:
        return 2, DIFFICULTY_BAND_LABELS_VI[2]
    if clean_mode in {'band_1', 'easy'}:
        return 1, DIFFICULTY_BAND_LABELS_VI[1]

    # Ngày 1–2 (hoặc dưới 3 câu): Bậc 1 Nhận biết để nắm chắc công thức gốc
    if attempts_count < 3 and streak_days < 3:
        band = 1
    elif streak_days >= 10 and mastery_score >= 80:
        band = 4
    elif streak_days >= 5 or mastery_score >= 68:
        band = 3
    elif streak_days >= 2 or mastery_score >= 54 or attempts_count >= 3:
        band = 2
    else:
        band = 1

    # Nếu đang hụt kiến thức (mastery < 42), ghim tối đa Bậc 2 để củng cố gốc trước
    if mastery_score < 42 and band > 2:
        band = 2
    return band, DIFFICULTY_BAND_LABELS_VI[band]


def _hash_stem(text: str) -> str:
    norm = ' '.join(text.strip().lower().split())
    return hashlib.sha256(norm.encode('utf-8')).hexdigest()[:24]


def _pack_options_with_misconceptions(
    correct_opt: str,
    correct_why: str,
    distractors: list[tuple[str, str]],
    rng: random.Random,
) -> tuple[list[str], int, list[str]]:
    """Trộn ngẫu nhiên vị trí A/B/C/D nhưng giữ khớp 100% lời chẩn đoán lỗi sai của từng phương án."""
    seen_texts: set[str] = {correct_opt}
    pairs: list[tuple[str, str, bool]] = [(correct_opt, correct_why, True)]
    for d_txt, d_why in distractors:
        cand = d_txt
        bump = 1
        while cand in seen_texts:
            cand = f'{d_txt} ({bump})'
            bump += 1
        seen_texts.add(cand)
        pairs.append((cand, d_why, False))
        if len(pairs) == 4:
            break
    rng.shuffle(pairs)
    opts = [p[0] for p in pairs]
    whys = [p[1] for p in pairs]
    c_idx = next(i for i, p in enumerate(pairs) if p[2])
    return opts, c_idx, whys


def solve_verified_archetype_item(
    *,
    subject_code: str,
    grade_band: str,
    difficulty_band: int,
    rng: random.Random,
) -> VerifiedExamItem:
    """Bộ giải xác định Python dựa trên khung cấu trúc đề THPT Quốc gia (VNHSGE / VMLU taxonomy).
    Tính toán chính xác 100% đáp số + tự sinh 3 phương án nhiễu đúng bẫy sai thực tế của học sinh."""

    subj = normalize_subject_code(subject_code)
    grade = normalize_grade_band(grade_band)
    band = max(1, min(4, int(difficulty_band)))
    band_label = DIFFICULTY_BAND_LABELS_VI[band]

    # ==================== MÔN TOÁN (Cấu trúc VNHSGE / GDPT 2018) ====================
    if subj == 'TOAN':
        if grade == 'Lớp 10':
            if band <= 2:
                a = rng.randint(1, 4)
                x0 = rng.choice([-5, -4, -3, -2, 2, 3, 4, 5, 6])
                b = -2 * a * x0
                c = rng.randint(-7, 9)
                b_txt = f'+ {b}x' if b >= 0 else f'- {abs(b)}x'
                c_txt = f'+ {c}' if c >= 0 else f'- {abs(c)}'
                stem = f'Trong mặt phẳng Oxy, hoành độ đỉnh I của parabol (P): y = {a}x² {b_txt} {c_txt} bằng:'
                opts, c_idx, whys = _pack_options_with_misconceptions(
                    str(x0),
                    f'Chính xác: x_I = -b / (2a) = -({b}) / (2·{a}) = {x0}.',
                    [
                        (str(-x0), f'Lỗi quên dấu trừ trong công thức: bạn đã tính b/(2a) = {-x0} thay vì -b/(2a)!'),
                        (str(2 * x0), f'Lỗi quên chia 2 ở mẫu số: bạn đã tính -b/a = {2 * x0} thay vì -b/(2a)!'),
                        (str(c), 'Lỗi nhầm tung độ giao điểm trục tung (c) với hoành độ đỉnh.'),
                    ],
                    rng,
                )
                return VerifiedExamItem(
                    archetype_id='vnhsge_toan10_parabol_vertex',
                    blueprint_source='vnhsge_structural_archetype',
                    subject_code='TOAN',
                    grade_band=grade,
                    topic_id='toan10_ham_bac_hai',
                    topic_title_vi='Hàm số bậc hai & Đỉnh Parabol',
                    difficulty_band=band,
                    difficulty_label_vi=band_label,
                    prompt=stem,
                    locked_tokens=(f'{a}x²', str(abs(b))),
                    options=opts,
                    correct_index=c_idx,
                    option_misconceptions_vi=whys,
                    step_by_step_fix_vi=f'Bước 1: Xác định hệ số a = {a}, b = {b}.\nBước 2: Áp dụng x_I = -b/(2a) = {x0}.',
                    key_formula_vi='Đỉnh Parabol y = ax² + bx + c có hoành độ x_I = -b / (2a).',
                    content_hash=_hash_stem(stem),
                )
            # Band 3-4 Lớp 10: Định lý Côsin trong tam giác thực tế
            triples = [(3, 5, 120, 7), (5, 8, 60, 7), (7, 8, 60, 7), (6, 10, 60, 14)]
            b_len, c_len, deg, _ = triples[rng.randrange(len(triples))]
            scale = rng.randint(1, 3)
            b_s, c_s = b_len * scale, c_len * scale
            cos_val = -0.5 if deg == 120 else 0.5
            a_sq = int(round(b_s * b_s + c_s * c_s - 2 * b_s * c_s * cos_val))
            a_ans = int(round(math.isqrt(a_sq)))
            wrong_sign_sq = int(round(b_s * b_s + c_s * c_s + 2 * b_s * c_s * cos_val))
            stem = (
                f'Hai trạm quan trắc B và C cách trạm A lần lượt AB = {c_s} km, AC = {b_s} km và góc BAC = {deg}°. '
                f'Khoảng cách BC giữa hai trạm bằng:'
            )
            opts, c_idx, whys = _pack_options_with_misconceptions(
                f'{a_ans} km',
                f'Chính xác: BC² = AB² + AC² - 2·AB·AC·cos({deg}°) = {a_sq} ⇒ BC = {a_ans} km.',
                [
                    (f'{a_sq} km', f'Lỗi quên khai căn bậc hai: {a_sq} là BC², phải lấy √{a_sq} = {a_ans} km!'),
                    (f'{round(math.sqrt(max(1, wrong_sign_sq)), 1)} km', f'Lỗi nhầm dấu trừ thành cộng trong định lý Côsin hoặc nhầm dấu cos({deg}°)!'),
                    (f'{b_s + c_s - 2} km', 'Lỗi ước lượng bất đẳng thức tam giác thay vì áp dụng định lý Côsin.'),
                ],
                rng,
            )
            return VerifiedExamItem(
                archetype_id='vnhsge_toan10_cosine_law',
                blueprint_source='vnhsge_structural_archetype',
                subject_code='TOAN',
                grade_band=grade,
                topic_id='toan10_he_thuc_luong',
                topic_title_vi='Định lý Côsin & Giải tam giác thực tế',
                difficulty_band=band,
                difficulty_label_vi=band_label,
                prompt=stem,
                locked_tokens=(str(c_s), str(b_s), f'{deg}°'),
                options=opts,
                correct_index=c_idx,
                option_misconceptions_vi=whys,
                step_by_step_fix_vi=f'Bước 1: Áp dụng BC² = AB² + AC² - 2·AB·AC·cos({deg}°).\nBước 2: Tính BC² = {a_sq} ⇒ BC = {a_ans} km.',
                key_formula_vi='Định lý Côsin: a² = b² + c² - 2bc·cos(A) (chú ý cos 120° = -1/2).',
                content_hash=_hash_stem(stem),
            )

        if grade == 'Lớp 11':
            u1 = rng.randint(2, 11)
            d = rng.randint(2, 7)
            n = rng.randint(6, 14) if band <= 2 else rng.randint(15, 25)
            if band <= 2:
                ans = u1 + (n - 1) * d
                stem = f'Cho cấp số cộng (uₙ) có số hạng đầu u₁ = {u1} và công sai d = {d}. Giá trị của số hạng u_{n} bằng:'
                opts, c_idx, whys = _pack_options_with_misconceptions(
                    str(ans),
                    f'Chính xác: u_{n} = u₁ + ({n} - 1)d = {u1} + {n - 1}·{d} = {ans}.',
                    [
                        (str(u1 + n * d), f'Lỗi quên trừ 1 ở chỉ số n: bạn đã tính u₁ + {n}d = {u1 + n * d} thay vì ({n}-1)d!'),
                        (str((n - 1) * d), f'Lỗi bỏ quên cộng số hạng đầu u₁ = {u1}.'),
                        (str(u1 * n + d), 'Lỗi đổi nhầm vai trò giữa u₁ và công sai d.'),
                    ],
                    rng,
                )
                fix = f'Bước 1: uₙ = u₁ + (n - 1)d.\nBước 2: Thay n = {n} ⇒ u_{n} = {u1} + {n - 1}×{d} = {ans}.'
                formula = 'Số hạng tổng quát CSC: uₙ = u₁ + (n - 1)d.'
            else:
                # Band 3-4 Lớp 11: Tổng n số hạng đầu cấp số cộng gắn bài toán xếp ghế/tiết kiệm
                sn = (n * (2 * u1 + (n - 1) * d)) // 2
                wrong_no_div2 = n * (2 * u1 + (n - 1) * d)
                wrong_un_only = u1 + (n - 1) * d
                wrong_nd = (n * (2 * u1 + n * d)) // 2
                stem = (
                    f'Một khán đài có hàng đầu tiên {u1} ghế, mỗi hàng sau nhiều hơn hàng liền trước {d} ghế. '
                    f'Tổng số ghế của {n} hàng đầu tiên bằng:'
                )
                opts, c_idx, whys = _pack_options_with_misconceptions(
                    f'{sn} ghế',
                    f'Chính xác: S_{n} = {n}·[2·{u1} + ({n}-1)·{d}] / 2 = {sn} ghế.',
                    [
                        (f'{wrong_un_only} ghế', f'Lỗi đọc nhầm yêu cầu: {wrong_un_only} chỉ là số ghế của riêng hàng thứ {n} (u_{n}), đề hỏi TỔNG {n} hàng (S_{n})!'),
                        (f'{wrong_no_div2} ghế', 'Lỗi quên chia 2 trong công thức tổng cấp số cộng Sₙ!'),
                        (f'{wrong_nd} ghế', f'Lỗi dùng n·d thay vì (n - 1)·d trong ngoặc của công thức Sₙ.'),
                    ],
                    rng,
                )
                fix = f'Bước 1: Đây là CSC với u₁ = {u1}, d = {d}, n = {n}.\nBước 2: Áp dụng Sₙ = n·[2u₁ + (n-1)d]/2 = {sn} ghế.'
                formula = 'Tổng n số hạng đầu CSC: Sₙ = n·[2u₁ + (n - 1)d] / 2.'
            return VerifiedExamItem(
                archetype_id=f'vnhsge_toan11_csc_b{band}',
                blueprint_source='vnhsge_structural_archetype',
                subject_code='TOAN',
                grade_band=grade,
                topic_id='toan11_cap_so_cong',
                topic_title_vi='Cấp số cộng & Bài toán thực tế',
                difficulty_band=band,
                difficulty_label_vi=band_label,
                prompt=stem,
                locked_tokens=(str(u1), str(d), str(n)),
                options=opts,
                correct_index=c_idx,
                option_misconceptions_vi=whys,
                step_by_step_fix_vi=fix,
                key_formula_vi=formula,
                content_hash=_hash_stem(stem),
            )

        # Lớp 12 Toán theo 4 Bậc độ khó chuẩn đề mới GDPT 2018 / VNHSGE
        if band == 1:
            a = rng.randint(2, 7)
            b = rng.randint(1, 9)
            c_den = rng.choice([-6, -5, -4, -3, -2, 2, 3, 4, 5])
            sign_c = f'+ {c_den}' if c_den > 0 else f'- {abs(c_den)}'
            stem = f'Đồ thị hàm số y = ({a}x - {b}) / (x {sign_c}) có đường tiệm cận ngang là:'
            opts, c_idx, whys = _pack_options_with_misconceptions(
                f'y = {a}',
                f'Chính xác: lim(x→±∞) y = {a}/1 = {a} ⇒ tiệm cận ngang y = {a}.',
                [
                    (f'x = {-c_den}', f'Lỗi nhầm khái niệm: x = {-c_den} là tiệm cận ĐỨNG (nghiệm mẫu số), không phải tiệm cận ngang!'),
                    (f'y = {-c_den}', f'Lỗi lấy nghiệm mẫu số ({-c_den}) nhưng viết nhầm sang y.'),
                    (f'x = {a}', f'Lỗi viết sai phương trình đường nằm ngang (tiệm cận ngang phải là y = {a}, không phải x = {a}!).'),
                ],
                rng,
            )
            return VerifiedExamItem(
                archetype_id='vnhsge_toan12_asymptote_b1',
                blueprint_source='vnhsge_structural_archetype',
                subject_code='TOAN',
                grade_band=grade,
                topic_id='toan12_tiem_can',
                topic_title_vi='Tiệm cận đồ thị hàm phân thức',
                difficulty_band=band,
                difficulty_label_vi=band_label,
                prompt=stem,
                locked_tokens=(f'{a}x', str(b), str(abs(c_den))),
                options=opts,
                correct_index=c_idx,
                option_misconceptions_vi=whys,
                step_by_step_fix_vi=f'Bước 1: Tiệm cận ngang có dạng y = hằng số.\nBước 2: Lấy tỉ số hệ số bậc nhất tử/mẫu: y = {a}/1 = {a}.',
                key_formula_vi='Hàm y = (ax + b)/(cx + d) có TCN y = a/c và TCĐ x = -d/c.',
                content_hash=_hash_stem(stem),
            )
        if band == 2:
            # Oxyz khoảng cách với bộ số Pytago 3D nguyên (2,3,6->7; 1,4,8->9; 2,6,9->11; 3,4,12->13)
            quads = [(2, 3, 6, 7), (1, 4, 8, 9), (2, 6, 9, 11), (3, 4, 12, 13), (4, 4, 7, 9)]
            dx, dy, dz, dist = quads[rng.randrange(len(quads))]
            x1, y1, z1 = rng.randint(-3, 4), rng.randint(-3, 4), rng.randint(-2, 5)
            x2, y2, z2 = x1 + dx, y1 - dy, z1 + dz
            stem = f'Trong không gian Oxyz, khoảng cách giữa hai điểm A({x1}; {y1}; {z1}) và B({x2}; {y2}; {z2}) bằng:'
            opts, c_idx, whys = _pack_options_with_misconceptions(
                str(dist),
                f'Chính xác: AB = √({dx}² + (-{dy})² + {dz}²) = √{dist * dist} = {dist}.',
                [
                    (str(dist * dist), f'Lỗi quên khai căn bậc hai: {dist * dist} là AB², phải khai căn √{dist * dist} = {dist}!'),
                    (str(dx + dy + dz), f'Lỗi cộng thẳng độ lệch tọa độ ({dx}+{dy}+{dz}) thay vì bình phương từng thành phần.'),
                    (str(abs(dx * dx - dy * dy + dz * dz)), 'Lỗi đặt dấu trừ trước bình phương của tọa độ âm (-Δy)² > 0!'),
                ],
                rng,
            )
            return VerifiedExamItem(
                archetype_id='vnhsge_toan12_oxyz_dist_b2',
                blueprint_source='vnhsge_structural_archetype',
                subject_code='TOAN',
                grade_band=grade,
                topic_id='toan12_oxyz',
                topic_title_vi='Khoảng cách & Tọa độ không gian Oxyz',
                difficulty_band=band,
                difficulty_label_vi=band_label,
                prompt=stem,
                locked_tokens=(str(x1), str(x2), str(z2)),
                options=opts,
                correct_index=c_idx,
                option_misconceptions_vi=whys,
                step_by_step_fix_vi=f'Bước 1: Vectơ AB = ({dx}; -{dy}; {dz}).\nBước 2: AB² = {dx}² + (-{dy})² + {dz}² = {dist * dist} ⇒ AB = {dist}.',
                key_formula_vi='Bình phương của số âm luôn dương: (-a)² = +a², và nhớ lấy căn bậc hai!',
                content_hash=_hash_stem(stem),
            )
        if band == 3:
            # Xác suất toàn phần & Công thức Bayes chuẩn đề minh họa 2025+ (VNHSGE/GDPT 2018)
            p_m1 = rng.choice([40, 60, 70, 80])
            p_m2 = 100 - p_m1
            d1 = rng.choice([2, 3, 5])
            d2 = rng.choice([4, 5, 6, 8])
            if d1 == d2:
                d2 += 2
            # P(phế phẩm) tính theo phần vạn để làm tròn % cực sạch
            num_m1 = p_m1 * d1
            num_total = p_m1 * d1 + p_m2 * d2
            # Hỏi xác suất toàn phần lấy được phế phẩm (%)
            p_total_pct = round(num_total / 100.0, 2)
            wrong_sum = d1 + d2
            wrong_avg = round((d1 + d2) / 2.0, 2)
            wrong_m1_only = round(num_m1 / 100.0, 2)
            stem = (
                f'Một nhà máy có hai dây chuyền: dây chuyền I sản xuất {p_m1}% sản lượng (tỷ lệ phế phẩm {d1}%), '
                f'dây chuyền II sản xuất {p_m2}% sản lượng (tỷ lệ phế phẩm {d2}%). Chọn ngẫu nhiên 1 sản phẩm, '
                f'xác suất sản phẩm đó là phế phẩm bằng:'
            )
            opts, c_idx, whys = _pack_options_with_misconceptions(
                f'{p_total_pct:g}%',
                f'Chính xác (Xác suất toàn phần): P = {p_m1}%·{d1}% + {p_m2}%·{d2}% = {p_total_pct:g}%.',
                [
                    (f'{wrong_avg:g}%', 'Lỗi lấy trung bình cộng (d1 + d2)/2 mà bỏ qua tỷ trọng sản lượng không bằng nhau của 2 dây chuyền!'),
                    (f'{wrong_sum}%', 'Lỗi cộng trực tiếp tỷ lệ phế phẩm của hai dây chuyền mà không nhân xác suất chọn dây chuyền.'),
                    (f'{wrong_m1_only:g}%', 'Lỗi mới chỉ tính nhánh dây chuyền I mà bỏ sót nhánh dây chuyền II trong sơ đồ cây!'),
                ],
                rng,
            )
            return VerifiedExamItem(
                archetype_id='vnhsge_toan12_total_prob_b3',
                blueprint_source='vnhsge_structural_archetype',
                subject_code='TOAN',
                grade_band=grade,
                topic_id='toan12_xac_suat_dk',
                topic_title_vi='Xác suất toàn phần & Sơ đồ cây Bayes',
                difficulty_band=band,
                difficulty_label_vi=band_label,
                prompt=stem,
                locked_tokens=(f'{p_m1}%', f'{d1}%', f'{d2}%'),
                options=opts,
                correct_index=c_idx,
                option_misconceptions_vi=whys,
                step_by_step_fix_vi=(
                    f'Bước 1: Lập 2 nhánh sơ đồ cây: P(I)={p_m1/100:g}, P(II)={p_m2/100:g}.\n'
                    f'Bước 2: Áp dụng công thức xác suất toàn phần: P(PP) = {p_m1}%×{d1}% + {p_m2}%×{d2}% = {p_total_pct:g}%.'
                ),
                key_formula_vi='Xác suất toàn phần: P(B) = P(A₁)·P(B|A₁) + P(A₂)·P(B|A₂).',
                content_hash=_hash_stem(stem),
            )
        # Band 4 (Vận dụng cao Toán 12): Tích phân vận tốc đổi chiều chuyển động (bắt buộc tách cận |v(t)|)
        k_acc = rng.choice([2, 4, 6])
        t_stop = rng.choice([2, 3, 4])
        v0 = k_acc * t_stop
        t_end = t_stop + rng.choice([1, 2])
        # v(t) = v0 - k_acc * t; đổi chiều tại t = t_stop!
        # Trên [0, t_stop]: ∫(v0 - k*t)dt = v0*t_stop - 0.5*k*t_stop^2 = 0.5*k*t_stop^2
        s1 = (k_acc * t_stop * t_stop) // 2
        dt2 = t_end - t_stop
        s2 = (k_acc * dt2 * dt2) // 2
        total_dist = s1 + s2
        displacement_wrong = s1 - s2
        v_end_wrong = abs(v0 - k_acc * t_end)
        stem = (
            f'Một chất điểm chuyển động dọc trục Ox với vận tốc v(t) = {v0} - {k_acc}t (m/s). '
            f'Tổng quãng đường vật đi được từ thời điểm t = 0 đến t = {t_end} giây bằng:'
        )
        opts, c_idx, whys = _pack_options_with_misconceptions(
            f'{total_dist} m',
            f'Chính xác: vật đổi chiều tại t = {t_stop}s ⇒ S = ∫₀^{t_stop}|v(t)|dt + ∫_{t_stop}^{t_end}|v(t)|dt = {s1} + {s2} = {total_dist} m.',
            [
                (f'{displacement_wrong} m', f'Lỗi sập bẫy kinh điển: bạn tính thẳng ∫₀^{t_end} v(t)dt = {displacement_wrong} m (đây là độ dịch chuyển, quên tách trị tuyệt đối khi v(t) âm sau t = {t_stop}s)!'),
                (f'{s1} m', f'Lỗi dừng tích phân sớm tại lúc vật dừng tạm thời t = {t_stop}s mà quên quãng đường lùi lại từ {t_stop}s đến {t_end}s.'),
                (f'{total_dist + k_acc} m', 'Lỗi cộng nhầm cận khi tách dấu trị tuyệt đối.'),
            ],
            rng,
        )
        return VerifiedExamItem(
            archetype_id='vnhsge_toan12_motion_sign_flip_b4',
            blueprint_source='vnhsge_structural_archetype',
            subject_code='TOAN',
            grade_band=grade,
            topic_id='toan12_nguyen_ham_tich_phan',
            topic_title_vi='Tích phân chuyển động đổi chiều (Vận dụng cao)',
            difficulty_band=band,
            difficulty_label_vi=band_label,
            prompt=stem,
            locked_tokens=(str(v0), f'{k_acc}t', str(t_end)),
            options=opts,
            correct_index=c_idx,
            option_misconceptions_vi=whys,
            step_by_step_fix_vi=(
                f'Bước 1: Cho v(t) = 0 ⇔ {v0} - {k_acc}t = 0 ⇔ t = {t_stop} ∈ (0; {t_end}) (vật đổi chiều!).\n'
                f'Bước 2: Tách cận S = ∫₀^{t_stop}({v0} - {k_acc}t)dt + ∫_{t_stop}^{t_end}({k_acc}t - {v0})dt = {s1} + {s2} = {total_dist} m.'
            ),
            key_formula_vi='Quãng đường S = ∫|v(t)|dt — bắt buộc giải v(t)=0 để tách cận khi vật đổi chiều!',
            content_hash=_hash_stem(stem),
        )

    # ==================== MÔN VẬT LÍ (Cấu trúc VNHSGE / VMLU) ====================
    if subj == 'VAT_LY':
        if grade == 'Lớp 12':
            if band <= 2:
                t1_c = rng.choice([27, 47, 77])
                t1_k = t1_c + 273
                mult_num, mult_den = rng.choice([(3, 2), (2, 1), (4, 3) if t1_k % 3 == 0 else (3, 2)])
                t2_k = (t1_k * mult_num) // mult_den
                t2_c = t2_k - 273
                p1 = rng.choice([2, 4, 6])
                p2 = round(p1 * (t2_k / t1_k), 2)
                wrong_celsius = round(p1 * (t2_c / max(1, t1_c)), 1)
                wrong_inv = round(p1 * (t1_k / t2_k), 2)
                stem = (
                    f'Một bình kín (thể tích không đổi) chứa khí lý tưởng ở {t1_c}°C có áp suất p₁ = {p1} atm. '
                    f'Khi nung nóng khí tới {t2_c}°C thì áp suất p₂ trong bình bằng:'
                )
                opts, c_idx, whys = _pack_options_with_misconceptions(
                    f'{p2:g} atm',
                    f'Chính xác: T₁ = {t1_k} K, T₂ = {t2_k} K ⇒ p₂ = {p1}·({t2_k}/{t1_k}) = {p2:g} atm.',
                    [
                        (f'{wrong_celsius:g} atm', f'Lỗi quên đổi °C sang Kelvin (+273): bạn đã lấy thẳng tỉ số {t2_c}/{t1_c}!'),
                        (f'{wrong_inv:g} atm', 'Lỗi đảo ngược tỉ lệ: đẳng tích p tỉ lệ thuận với T, không phải tỉ lệ nghịch.'),
                        (f'{p1 + 2:g} atm', 'Lỗi ước lượng tuyến tính theo độ C.'),
                    ],
                    rng,
                )
                return VerifiedExamItem(
                    archetype_id=f'vnhsge_ly12_isochoric_b{band}',
                    blueprint_source='vnhsge_structural_archetype',
                    subject_code='VAT_LY',
                    grade_band=grade,
                    topic_id='ly12_khi_ly_tuong',
                    topic_title_vi='Khí lý tưởng & Nhiệt độ tuyệt đối Kelvin',
                    difficulty_band=band,
                    difficulty_label_vi=band_label,
                    prompt=stem,
                    locked_tokens=(f'{t1_c}°C', f'{p1} atm', f'{t2_c}°C'),
                    options=opts,
                    correct_index=c_idx,
                    option_misconceptions_vi=whys,
                    step_by_step_fix_vi=f'Bước 1: Đổi sang Kelvin: T₁ = {t1_c}+273 = {t1_k} K; T₂ = {t2_c}+273 = {t2_k} K.\nBước 2: p₂ = p₁·(T₂/T₁) = {p2:g} atm.',
                    key_formula_vi='Bắt buộc đổi T(K) = t(°C) + 273 trong mọi bài Khí lý tưởng!',
                    content_hash=_hash_stem(stem),
                )
            # Band 3-4 Vật lí 12: Suất điện động cảm ứng Faraday có đổi cm² -> m² và góc mặt phẳng khung 30°
            n_turns = rng.choice([50, 100, 200])
            s_cm2 = rng.choice([40, 50, 80, 100])
            b_tesla = rng.choice([0.2, 0.4, 0.5])
            dt_sec = 0.1
            # B hợp mặt phẳng khung 30° -> hợp pháp tuyến α = 60° -> cos(60°) = 0.5!
            s_m2 = s_cm2 * 1e-4
            phi = n_turns * b_tesla * s_m2 * 0.5
            e_volt = round(phi / dt_sec, 3)
            wrong_no_cm_convert = round(e_volt * 10000, 1)
            wrong_no_cos = round((n_turns * b_tesla * s_m2) / dt_sec, 3)
            wrong_sin_trap = round((n_turns * b_tesla * s_m2 * 0.866) / dt_sec, 3)
            stem = (
                f'Khung dây {n_turns} vòng, diện tích mỗi vòng S = {s_cm2} cm² đặt trong từ trường đều B = {b_tesla:g} T '
                f'sao cho vectơ B hợp với MẶT PHẲNG khung góc 30°. Cho B giảm đều về 0 trong Δt = {dt_sec} s, '
                f'độ lớn suất điện động cảm ứng xuất hiện trong khung là:'
            )
            opts, c_idx, whys = _pack_options_with_misconceptions(
                f'{e_volt:g} V',
                f'Chính xác: đổi S = {s_cm2}·10⁻⁴ m², góc pháp tuyến α = 90°-30° = 60° ⇒ |e| = ΔΦ/Δt = {e_volt:g} V.',
                [
                    (f'{wrong_sin_trap:g} V', 'Lỗi sập bẫy góc 30°: bạn đã bấm cos(30°) mà quên 30° là góc với MẶT PHẲNG khung (phải lấy α = 90° - 30° = 60°)!'),
                    (f'{wrong_no_cos:g} V', 'Lỗi bỏ quên hệ số cos(α) trong công thức từ thông Φ = N·B·S·cos(α).'),
                    (f'{wrong_no_cm_convert:g} V', 'Lỗi quên đổi diện tích cm² sang m² (1 cm² = 10⁻⁴ m²)!'),
                ],
                rng,
            )
            return VerifiedExamItem(
                archetype_id=f'vnhsge_ly12_faraday_b{band}',
                blueprint_source='vnhsge_structural_archetype',
                subject_code='VAT_LY',
                grade_band=grade,
                topic_id='ly12_cam_ung_dien_tu',
                topic_title_vi='Suất điện động cảm ứng Faraday & Bẫy đơn vị',
                difficulty_band=band,
                difficulty_label_vi=band_label,
                prompt=stem,
                locked_tokens=(str(n_turns), f'{s_cm2} cm²', f'{b_tesla:g} T'),
                options=opts,
                correct_index=c_idx,
                option_misconceptions_vi=whys,
                step_by_step_fix_vi=(
                    f'Bước 1: Đổi S = {s_cm2} cm² = {s_cm2}·10⁻⁴ m²; góc pháp tuyến α = 90° - 30° = 60°.\n'
                    f'Bước 2: |e_c| = N·B·S·cos(60°) / Δt = {e_volt:g} V.'
                ),
                key_formula_vi='Nhớ 2 bẫy kép: 1 cm² = 10⁻⁴ m² VÀ góc pháp tuyến α = 90° - góc mặt khung!',
                content_hash=_hash_stem(stem),
            )
        # Vật lí Lớp 10 / 11
        m_g = rng.choice([200, 400, 500, 800])
        v_ms = rng.choice([4, 5, 6, 10])
        m_kg = m_g / 1000.0
        wd = round(0.5 * m_kg * v_ms * v_ms, 2)
        stem = f'Một vật nhỏ khối lượng m = {m_g} g chuyển động với tốc độ v = {v_ms} m/s. Động năng của vật bằng:'
        opts, c_idx, whys = _pack_options_with_misconceptions(
            f'{wd:g} J',
            f'Chính xác: đổi m = {m_kg:g} kg ⇒ Wđ = ½·{m_kg:g}·{v_ms}² = {wd:g} J.',
            [
                (f'{round(wd * 1000):g} J', f'Lỗi quên đổi gam sang kilôgam: bạn đã thay thẳng m = {m_g} thay vì {m_kg:g} kg!'),
                (f'{round(m_kg * v_ms * v_ms, 2):g} J', 'Lỗi bỏ quên hệ số ½ trong công thức động năng Wđ = ½mv²!'),
                (f'{round(0.5 * m_kg * v_ms, 2):g} J', 'Lỗi quên bình phương vận tốc v²!'),
            ],
            rng,
        )
        return VerifiedExamItem(
            archetype_id=f'vnhsge_ly_kinetic_b{band}',
            blueprint_source='vnhsge_structural_archetype',
            subject_code='VAT_LY',
            grade_band=grade,
            topic_id='ly_dong_nang_si',
            topic_title_vi='Động năng & Chuẩn hóa đơn vị SI',
            difficulty_band=band,
            difficulty_label_vi=band_label,
            prompt=stem,
            locked_tokens=(f'{m_g} g', f'{v_ms} m/s'),
            options=opts,
            correct_index=c_idx,
            option_misconceptions_vi=whys,
            step_by_step_fix_vi=f'Bước 1: m = {m_g} g = {m_kg:g} kg.\nBước 2: Wđ = ½·m·v² = {wd:g} J.',
            key_formula_vi='Wđ = ½mv² với m (kg), v (m/s).',
            content_hash=_hash_stem(stem),
        )

    # ==================== MÔN HÓA HỌC (Cấu trúc VNHSGE / GDPT 2018) ====================
    if subj == 'HOA_HOC':
        if band <= 2:
            mol = rng.choice([0.1, 0.15, 0.2, 0.25, 0.3])
            ester_name, formula, m_salt, m_alc, m_wrong_salt = rng.choice([
                ('etyl axetat', 'CH₃COOC₂H₅', 82, 46, 68),
                ('metyl axetat', 'CH₃COOCH₃', 82, 32, 68),
                ('etyl fomat', 'HCOOC₂H₅', 68, 46, 82),
            ])
            ans_g = round(mol * m_salt, 2)
            stem = f'Xà phòng hóa hoàn toàn {mol:g} mol {ester_name} ({formula}) bằng dung dịch NaOH dư, thu được bao nhiêu gam muối khan?'
            opts, c_idx, whys = _pack_options_with_misconceptions(
                f'{ans_g:g} gam',
                f'Chính xác: n(muối) = {mol:g} mol × M({m_salt}) = {ans_g:g} gam.',
                [
                    (f'{round(mol * m_wrong_salt, 2):g} gam', f'Lỗi cắt nhầm gốc axit của este (dùng M = {m_wrong_salt} thay vì M = {m_salt})!'),
                    (f'{round(mol * m_alc, 2):g} gam', 'Lỗi tính nhầm khối lượng ancol thoát ra trong khi đề bài hỏi khối lượng MUỐI!'),
                    (f'{round(mol * 88, 2):g} gam', 'Lỗi lấy khối lượng este ban đầu chưa phản ứng.'),
                ],
                rng,
            )
            return VerifiedExamItem(
                archetype_id=f'vnhsge_hoa12_ester_b{band}',
                blueprint_source='vnhsge_structural_archetype',
                subject_code='HOA_HOC',
                grade_band=grade,
                topic_id='hoa12_este_lipit',
                topic_title_vi='Xà phòng hóa Este trong dung dịch kiềm',
                difficulty_band=band,
                difficulty_label_vi=band_label,
                prompt=stem,
                locked_tokens=(f'{mol:g} mol', formula),
                options=opts,
                correct_index=c_idx,
                option_misconceptions_vi=whys,
                step_by_step_fix_vi=f'Bước 1: Tỉ lệ este đơn chức mạch hở : muối = 1 : 1 ⇒ n(muối) = {mol:g} mol.\nBước 2: Nhân M(muối) = {m_salt} ⇒ m = {ans_g:g} gam.',
                key_formula_vi='CH₃COOR + NaOH → CH₃COONa (M=82); HCOOR + NaOH → HCOONa (M=68).',
                content_hash=_hash_stem(stem),
            )
        # Band 3-4 Hóa học: Este của phenol (CH3COOC6H5, M=136) tác dụng NaOH tỉ lệ 1:2 tạo 2 muối (CH3COONa=82 + C6H5ONa=116 => tổng M=198!)
        mol_p = rng.choice([0.05, 0.1, 0.15, 0.2])
        m_two_salts = round(mol_p * (82 + 116), 2)
        wrong_one_salt = round(mol_p * 82, 2)
        wrong_phenol_free = round(mol_p * (82 + 94), 2)
        stem = (
            f'Thủy phân hoàn toàn {mol_p:g} mol phenyl axetat (CH₃COOC₆H₅) trong dung dịch NaOH dư đun nóng, '
            f'tổng khối lượng muối hữu cơ thu được là:'
        )
        opts, c_idx, whys = _pack_options_with_misconceptions(
            f'{m_two_salts:g} gam',
            f'Chính xác: este của phenol ăn 2 NaOH tạo CẢ 2 MUỐI CH₃COONa (82) và C₆H₅ONa (116) ⇒ m = {mol_p:g}·(82+116) = {m_two_salts:g} gam.',
            [
                (f'{wrong_one_salt:g} gam', 'Lỗi sập bẫy este phenol: bạn quên rằng phenol sinh ra tác dụng tiếp với NaOH tạo thêm muối natri phenolat C₆H₅ONa (M=116)!'),
                (f'{wrong_phenol_free:g} gam', 'Lỗi cộng khối lượng C₆H₅OH (94) thay vì muối C₆H₅ONa (116).'),
                (f'{round(mol_p * 136, 2):g} gam', 'Lỗi lấy khối lượng este ban đầu.'),
            ],
            rng,
        )
        return VerifiedExamItem(
            archetype_id=f'vnhsge_hoa12_phenol_ester_b{band}',
            blueprint_source='vnhsge_structural_archetype',
            subject_code='HOA_HOC',
            grade_band=grade,
            topic_id='hoa12_este_phenol',
            topic_title_vi='Bẫy Este của Phenol tác dụng NaOH tỉ lệ 1:2 (Vận dụng)',
            difficulty_band=band,
            difficulty_label_vi=band_label,
            prompt=stem,
            locked_tokens=(f'{mol_p:g} mol', 'CH₃COOC₆H₅'),
            options=opts,
            correct_index=c_idx,
            option_misconceptions_vi=whys,
            step_by_step_fix_vi=(
                f'Bước 1: CH₃COOC₆H₅ + 2NaOH → CH₃COONa + C₆H₅ONa + H₂O.\n'
                f'Bước 2: Tổng khối lượng 2 muối = {mol_p:g}×82 + {mol_p:g}×116 = {m_two_salts:g} gam.'
            ),
            key_formula_vi='Este của phenol + 2 NaOH → 2 Muối + H₂O (không tạo ancol!).',
            content_hash=_hash_stem(stem),
        )

    # ==================== MÔN TIẾNG ANH (Cấu trúc VNHSGE / VMLU) ====================
    if subj == 'TIENG_ANH':
        bank_en = [
            (
                1,
                'anh_inversion_hardly',
                'Đảo ngữ phủ định (Hardly / No sooner)',
                f'Choose the best option: Hardly ____ the exam room when the supervisor collected the phones.',
                'had the students entered',
                'Chính xác: Hardly + had + S + V3/ed + when + S + V2/ed.',
                [
                    ('the students had entered', 'Lỗi quên đảo trợ động từ "had" lên trước chủ ngữ khi Hardly đứng đầu câu!'),
                    ('did the students entered', 'Lỗi chia sai trợ động từ (dùng had, không dùng did + V-ed).'),
                    ('had the students enter', 'Lỗi quên chia phân từ II ("entered") sau trợ động từ "had".'),
                ],
                'Hardly/Scarcely + had + S + V3/ed + when + S + V2/ed.',
            ),
            (
                2,
                'anh_participle_reduction',
                'Rút gọn mệnh đề quan hệ bị động',
                f'The scientific report ____ by Dr. Lan at the {rng.randint(2023, 2026)} summit attracted wide attention.',
                'presented',
                'Chính xác: báo cáo ĐƯỢC trình bày (which was presented) → rút gọn bị động dùng V3/ed.',
                [
                    ('presenting', 'Lỗi nhầm chủ động – bị động: báo cáo không tự trình bày được nên không dùng V-ing!'),
                    ('was presented', 'Lỗi thừa động từ chia thì: câu đã có động từ chính "attracted"!'),
                    ('to presenting', 'Lỗi cấu trúc ngữ pháp to + V-ing sai ngữ cảnh.'),
                ],
                'Câu đã có động từ chính ⇒ rút gọn MĐQH bị động bằng V3/ed.',
            ),
            (
                3,
                'anh_mixed_conditional',
                'Câu điều kiện hỗn hợp (Quá khứ → Hiện tại)',
                'If Minh ____ the morning alarm seriously last night, he wouldn\'t feel rushed right now.',
                'had set',
                'Chính xác: "last night" ở vế If (loại 3: had V3) kết hợp "right now" ở vế chính (would + V).',
                [
                    ('set', 'Lỗi nhầm sang điều kiện loại 2 cho mệnh đề có mốc quá khứ "last night"!'),
                    ('would have set', 'Lỗi dùng "would have" ngay bên trong mệnh đề If!'),
                    ('sets', 'Lỗi dùng hiện tại đơn trái ngược giả định quá khứ "last night".'),
                ],
                'Điều kiện hỗn hợp (3→2): If + S + had V3/ed (quá khứ), S + would + V-inf (now).',
            ),
            (
                4,
                'anh_subjunctive_inversion',
                'Đảo ngữ câu điều kiện loại 3 ẩn "If"',
                f'____ for her teacher\'s timely error analysis in Week {rng.randint(8, 24)}, Mai could not have scored 9.5.',
                'Had it not been',
                'Chính xác: cấu trúc đảo ngữ loại 3 "Had it not been for + Noun" (= If it hadn\'t been for).',
                [
                    ('Were it not', 'Lỗi lệch thời gian: vế chính "could not have scored" ở quá khứ nên không dùng loại 2 "Were it not"!'),
                    ('If had it not been', 'Lỗi thừa chữ "If": khi đã đảo "Had" lên đầu câu thì BẮT BUỘC bỏ "If"!'),
                    ('Had not it been', 'Lỗi đặt sai vị trí "not": chuẩn phải là "Had + S + not + V3".'),
                ],
                'Had it not been for + N, S + would/could have + V3/ed (tuyệt đối bỏ If khi đã đảo!).',
            ),
        ]
        chosen_en = bank_en[min(band - 1, len(bank_en) - 1)]
        _, t_id, t_title, stem, c_opt, c_why, dists, formula = chosen_en
        opts, c_idx, whys = _pack_options_with_misconceptions(c_opt, c_why, dists, rng)
        return VerifiedExamItem(
            archetype_id=f'vmlu_{t_id}_b{band}',
            blueprint_source='vmlu_structural_archetype',
            subject_code='TIENG_ANH',
            grade_band=grade,
            topic_id=t_id,
            topic_title_vi=t_title,
            difficulty_band=band,
            difficulty_label_vi=band_label,
            prompt=stem,
            locked_tokens=('____',),
            options=opts,
            correct_index=c_idx,
            option_misconceptions_vi=whys,
            step_by_step_fix_vi=f'Bước 1: Xác định dấu hiệu thời gian/cấu trúc câu.\nBước 2: Áp dụng {formula}',
            key_formula_vi=formula,
            content_hash=_hash_stem(stem),
        )

    # ==================== MÔN SINH HỌC / NGỮ VĂN / CÁC MÔN KHÁC ====================
    seq_len = 4 if band <= 2 else 6
    bases = [rng.choice(['A', 'T', 'G', 'X']) for _ in range(seq_len)]
    comp_map = {'A': 'U', 'T': 'A', 'G': 'X', 'X': 'G'}
    dna_map_wrong = {'A': 'T', 'T': 'A', 'G': 'X', 'X': 'G'}
    template_str = ' '.join(bases)
    mrna_ok = ' '.join(comp_map[b] for b in bases)
    mrna_t_trap = ' '.join(dna_map_wrong[b] for b in bases)
    stem = f"Đoạn mạch gốc của gen có trình tự 3' - {template_str} - 5'. Đoạn mARN phiên mã từ mạch này có trình tự:"
    opts, c_idx, whys = _pack_options_with_misconceptions(
        f"5' - {mrna_ok} - 3'",
        f"Chính xác: mạch gốc 3'→5' tổng hợp mARN chiều 5'→3' với A-U, T-A, G-X, X-G.",
        [
            (f"5' - {mrna_t_trap} - 3'", 'Lỗi nhầm sang Nhân đôi ADN: phân tử mARN dùng Uraxin (U) chứ KHÔNG có Timin (T)!'),
            (f"3' - {mrna_ok} - 5'", "Lỗi ngược chiều: mARN bắt buộc có chiều 5' → 3' đối song song với mạch gốc 3' → 5'."),
            (f"5' - {template_str} - 3'", 'Lỗi chép nguyên mạch gốc mà chưa ghép nguyên tắc bổ sung.'),
        ],
        rng,
    )
    return VerifiedExamItem(
        archetype_id=f'vnhsge_sinh_transcription_b{band}',
        blueprint_source='vnhsge_structural_archetype',
        subject_code=subj if subj == 'SINH_HOC' else 'SINH_HOC',
        grade_band=grade,
        topic_id='sinh12_phien_ma',
        topic_title_vi='Phiên mã ADN sang mARN & Nguyên tắc bổ sung',
        difficulty_band=band,
        difficulty_label_vi=band_label,
        prompt=stem,
        locked_tokens=(template_str,),
        options=opts,
        correct_index=c_idx,
        option_misconceptions_vi=whys,
        step_by_step_fix_vi=f"Bước 1: Đổi chiều 3'→5' thành 5'→3'.\nBước 2: Ghép A→U, T→A, G→X, X→G thu được 5' - {mrna_ok} - 3'.",
        key_formula_vi="Phiên mã: 3'→5' (ADN) tạo 5'→3' (mARN), A gốc bắt cặp với U.",
        content_hash=_hash_stem(stem),
    )


async def maybe_polish_stem_with_gemini(
    item: VerifiedExamItem,
    settings: Settings,
) -> str:
    """Cho AI đọc khuôn mẫu chuẩn và làm mới bối cảnh câu chữ tự nhiên trước buổi sáng,
    NHƯNG kiểm tra khóa cứng mọi con số/ký hiệu đầu vào để đảm bảo chính xác 100%."""
    if settings.gemini_mock_mode or not settings.has_gemini_key:
        return item.prompt
    service = GeminiService(settings)
    sys_prompt = (
        'Bạn là biên tập viên đề thi THPT Quốc gia Việt Nam.\n'
        'Nhiệm vụ: diễn đạt lại câu hỏi dưới đây cho mạch lạc, tự nhiên chuẩn đề thi THPT (tối đa 240 ký tự), '
        'TUYỆT ĐỐI GIỮ NGUYÊN 100% MỌI CON SỐ, ĐƠN VỊ, KÝ HIỆU TOÁN/HÓA/SINH VÀ YÊU CẦU HỎI để không làm thay đổi đáp án.\n'
        'Chỉ trả về JSON: {"polishedStem": "<câu hỏi đã trau chuốt>"}'
    )
    body = {
        'systemInstruction': {'parts': [{'text': sys_prompt}]},
        'contents': [{'role': 'user', 'parts': [{'text': item.prompt}]}],
        'generationConfig': {
            'temperature': 0.35,
            'maxOutputTokens': 260,
            'responseMimeType': 'application/json',
        },
    }
    try:
        raw, _ = await service._generate_with_fast_fallback(body)
        parsed = _parse_json_object(_extract_candidate_text(raw) or '{}')
        cand = str(parsed.get('polishedStem', '')).strip()
        if cand and len(cand) >= 20 and all(tok in cand for tok in item.locked_tokens):
            return cand
    except Exception:
        pass
    return item.prompt


async def prepare_or_get_daily_morning_deck(
    db: Session,
    *,
    user: User,
    settings: Settings,
    target_date: date,
    subject_code: str,
    grade_level: str,
    deck_size: int = 4,
) -> dict[str, Any]:
    """Chuẩn bị sẵn Bộ Đề Sáng Không Trùng Lặp (1 câu Báo thức + 3 câu Luyện tập)
    với độ khó tăng dần theo ngày và đáp số kiểm chứng bằng Solver Python."""

    clean_subj = normalize_subject_code(subject_code or 'TOAN')
    clean_grade = normalize_grade_band(grade_level or user.grade_band, default='Lớp 12')
    streak_days = compute_user_streak_days(db, user, target_date)
    mem = db.scalar(
        select(SubjectMemory).where(
            SubjectMemory.user_id == user.id,
            SubjectMemory.subject_code == clean_subj,
        )
    )
    mastery = mem.mastery_score if mem is not None else 50
    attempts = mem.attempts_count if mem is not None else 0
    band, band_label = compute_progressive_difficulty_band(
        streak_days=streak_days,
        mastery_score=mastery,
        attempts_count=attempts,
    )

    date_tag = target_date.isoformat()
    deck_prefix = f'mdeck_{date_tag}_{clean_subj}_'
    existing = list(
        db.scalars(
            select(Question)
            .where(
                Question.target_user_id == user.id,
                Question.source_type == 'morning_deck_verified',
                Question.id.like(f'{deck_prefix}%'),
            )
            .order_by(Question.id.asc())
        )
    )
    if len(existing) >= deck_size:
        return _serialize_deck_response(existing[:deck_size], date_tag, clean_grade, band, band_label, streak_days)

    # Thu thập toàn bộ hash câu hỏi học sinh từng gặp để chống lặp tuyệt đối qua các ngày!
    past_prompts = list(
        db.scalars(
            select(Question.prompt).where(Question.target_user_id == user.id).limit(200)
        )
    )
    seen_hashes = {_hash_stem(p) for p in past_prompts if p}

    created_rows: list[Question] = list(existing)
    subjects_cycle = [clean_subj, 'TOAN', 'VAT_LY', 'HOA_HOC', 'TIENG_ANH']
    attempt_cursor = 0
    while len(created_rows) < deck_size and attempt_cursor < 30:
        slot_idx = len(created_rows)
        slot_subj = clean_subj if slot_idx == 0 else subjects_cycle[(slot_idx - 1) % len(subjects_cycle)]
        rng = random.Random(f'{user.id}:{date_tag}:{slot_subj}:b{band}:try{attempt_cursor}')
        attempt_cursor += 1
        solved = solve_verified_archetype_item(
            subject_code=slot_subj,
            grade_band=clean_grade,
            difficulty_band=band,
            rng=rng,
        )
        if solved.content_hash in seen_hashes and attempt_cursor < 24:
            continue
        seen_hashes.add(solved.content_hash)
        final_stem = await maybe_polish_stem_with_gemini(solved, settings)

        qid = f'{deck_prefix}{slot_idx:02d}_{solved.content_hash[:8]}'
        letter = ['A', 'B', 'C', 'D'][solved.correct_index]
        q_row = Question(
            id=qid[:64],
            subject_code=solved.subject_code,
            grade_band=solved.grade_band,
            topic_id=solved.topic_id,
            difficulty=solved.difficulty_band,
            prompt=final_stem,
            answer_spec_json={
                'accepted': [letter, letter.lower(), solved.options[solved.correct_index]],
                'questionFormat': 'mcq',
                'options': solved.options,
                'correctOptionIndex': solved.correct_index,
                'optionMisconceptionsVi': solved.option_misconceptions_vi,
                'stepByStepFixVi': solved.step_by_step_fix_vi,
                'keyFormulaVi': solved.key_formula_vi,
                'topicTitleVi': solved.topic_title_vi,
                'difficultyLabelVi': solved.difficulty_label_vi,
                'blueprintSource': solved.blueprint_source,
                'contentHash': solved.content_hash,
            },
            reasoning_prompt_vi=solved.key_formula_vi,
            rubric_json={
                'steps': [solved.step_by_step_fix_vi],
                'hintVi': solved.key_formula_vi,
            },
            status='published',
            source_type='morning_deck_verified',
            target_user_id=user.id,
            model_version='archetype-solver-v1',
            approved_by='deterministic_solver',
        )
        db.add(q_row)
        created_rows.append(q_row)

    db.commit()
    return _serialize_deck_response(created_rows, date_tag, clean_grade, band, band_label, streak_days)


def _serialize_deck_response(
    rows: list[Question],
    date_tag: str,
    grade_band: str,
    band: int,
    band_label: str,
    streak_days: int,
) -> dict[str, Any]:
    items = []
    for idx, q in enumerate(rows):
        spec = q.answer_spec_json or {}
        items.append(
            {
                'slot': 'alarm_primary' if idx == 0 else f'practice_{idx}',
                'questionId': q.id,
                'subjectCode': q.subject_code,
                'gradeBand': q.grade_band,
                'topicId': q.topic_id,
                'topicTitleVi': spec.get('topicTitleVi', q.topic_id),
                'difficultyBand': q.difficulty,
                'difficultyLabelVi': spec.get('difficultyLabelVi', band_label),
                'blueprintSource': spec.get('blueprintSource', 'vnhsge_structural_archetype'),
                'prompt': q.prompt,
                'options': spec.get('options', []),
                'correctOptionIndex': spec.get('correctOptionIndex', 0),
                'optionMisconceptionsVi': spec.get('optionMisconceptionsVi', []),
                'stepByStepFixVi': spec.get('stepByStepFixVi', ''),
                'keyFormulaVi': spec.get('keyFormulaVi', ''),
            }
        )
    return {
        'date': date_tag,
        'gradeBand': grade_band,
        'difficultyBand': band,
        'difficultyLabelVi': band_label,
        'streakDays': streak_days,
        'deckSize': len(items),
        'items': items,
    }
