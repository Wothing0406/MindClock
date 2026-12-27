from __future__ import annotations

from dataclasses import dataclass, field
from datetime import date, datetime, timezone
import hashlib
import math
import random
from typing import Any

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.config import Settings
from app.db.models import Question, SubjectMemory, TimetableSlot, User, XpLedger
from app.services.eduskills_adapter import normalize_subject_code
from app.services.gemini_service import GeminiService, _extract_candidate_text, _parse_json_object
from app.services.progression import STREAK_XP_REASONS, review_streak
from app.services.subject_memory_service import normalize_grade_band

DIFFICULTY_BAND_LABELS_VI: dict[int, str] = {
    1: 'Bậc 1/4 · Khởi động nền tảng THPT',
    2: 'Bậc 2/4 · Hiểu sâu & liên hệ',
    3: 'Bậc 3/4 · Tình huống thực tế nhiều bước',
    4: 'Bậc 4/4 · Thử thách tổng hợp (8.5–10đ)',
}

EXAM_PART_LABELS_VI: dict[int, str] = {
    1: 'PHẦN I · Trắc nghiệm 4 phương án lựa chọn',
    2: 'PHẦN II · Trắc nghiệm Đúng / Sai (4 mệnh đề a, b, c, d)',
    3: 'PHẦN III · Trắc nghiệm Trả lời ngắn (Tự điền đáp số)',
}


def get_realtime_curriculum_focus(grade_band: str, month: int) -> dict[str, Any]:
    """Ánh xạ phân phối chương trình THPT GDPT 2018 theo đúng tháng thực tế trong năm học.
    Ví dụ Tháng 11–12 (Cuối HK1): Lớp 12 đang học Vectơ trong không gian & Hệ trục tọa độ Oxyz + Mẫu số liệu ghép nhóm."""
    grade = normalize_grade_band(grade_band)
    m = max(1, min(12, int(month)))
    if m in {9, 10}:
        phase = 'Đầu Học kỳ 1 (Tháng 9–10)'
        focus = {
            'Lớp 12': 'Ứng dụng đạo hàm khảo sát hàm số & Bài toán thực tế tối ưu',
            'Lớp 11': 'Hàm số lượng giác & Phương trình lượng giác vận dụng',
            'Lớp 10': 'Mệnh đề, Tập hợp & Hệ bất phương trình bậc nhất hai ẩn tối ưu lợi nhuận',
        }[grade]
    elif m in {11, 12}:
        phase = 'Giữa & Cuối Học kỳ 1 (Tháng 11–12)'
        focus = {
            'Lớp 12': 'Vectơ trong không gian, Hệ trục tọa độ Oxyz & Các số đặc trưng mẫu số liệu ghép nhóm',
            'Lớp 11': 'Dãy số - Cấp số, Giới hạn - Hàm số liên tục & Quan hệ song song trong không gian',
            'Lớp 10': 'Hệ thức lượng trong tam giác, Vectơ & Tích vô hướng ứng dụng lực vật lí',
        }[grade]
    elif m in {1, 2, 3}:
        phase = 'Học kỳ 2 (Tháng 1–3)'
        focus = {
            'Lớp 12': 'Nguyên hàm - Tích phân ứng dụng, Phương trình Mặt phẳng/Đường thẳng/Mặt cầu Oxyz & Xác suất Bayes',
            'Lớp 11': 'Hàm số mũ - Lôgarit, Đạo hàm & Quan hệ vuông góc trong không gian',
            'Lớp 10': 'Phương pháp tọa độ trong mặt phẳng Oxy, Đại số tổ hợp & Xác suất',
        }[grade]
    else:
        phase = 'Tổng ôn Thực chiến THPT & ĐGNL (Tháng 4–8)'
        focus = {
            'Lớp 12': 'Tổng ôn toàn diện 3 Phần Đề Tốt nghiệp THPT (Hàm số, Oxyz, Tích phân, Xác suất Bayes)',
            'Lớp 11': 'Tổng ôn Đạo hàm, Khoảng cách - Góc không gian & Xác suất biến cố độc lập',
            'Lớp 10': 'Tổng ôn Đường tròn - Ba đường Conic Oxy & Xác suất cổ điển',
        }[grade]
    return {
        'month': m,
        'phaseLabelVi': phase,
        'currentFocusVi': focus,
        'reviewMinimumBand': 3,
    }


@dataclass(frozen=True)
class TrueFalseStatement:
    key: str  # 'a' | 'b' | 'c' | 'd'
    text_vi: str
    is_true: bool
    explanation_vi: str

    def to_dict(self) -> dict[str, Any]:
        return {
            'key': self.key,
            'textVi': self.text_vi,
            'isTrue': self.is_true,
            'explanationVi': self.explanation_vi,
        }


@dataclass(frozen=True)
class VerifiedExamItem:
    archetype_id: str
    blueprint_source: str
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
    exam_part: int = 1  # 1: MCQ 4 lựa chọn | 2: Đúng/Sai 4 ý a,b,c,d | 3: Trả lời ngắn
    exam_part_label_vi: str = EXAM_PART_LABELS_VI[1]
    question_format: str = 'mcq'  # 'mcq' | 'true_false_4' | 'short_answer'
    is_review_topic: bool = False
    statements: tuple[TrueFalseStatement, ...] = field(default_factory=tuple)
    short_answer_canonical: str = ''
    accepted_answers: tuple[str, ...] = field(default_factory=tuple)
    short_answer_unit_hint_vi: str = ''


def compute_user_streak_days(db: Session, user: User, target_date: date) -> int:
    from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

    tz_name = getattr(user, 'time_zone', None) or 'Asia/Ho_Chi_Minh'
    try:
        tz = ZoneInfo(tz_name)
    except ZoneInfoNotFoundError:
        tz = ZoneInfo('Asia/Ho_Chi_Minh')
    events = list(
        db.scalars(
            select(XpLedger.created_at).where(
                XpLedger.user_id == user.id,
                XpLedger.delta > 0,
                XpLedger.reason.in_(STREAK_XP_REASONS),
            )
        )
    )
    ref_dt = datetime(target_date.year, target_date.month, target_date.day, 23, 59, 59, tzinfo=tz).astimezone(timezone.utc)
    return review_streak(events, tz_name, ref_dt)


def compute_progressive_difficulty_band(
    *,
    streak_days: int,
    mastery_score: int,
    attempts_count: int,
    explicit_mode: str = '',
) -> tuple[int, str]:
    clean_mode = (explicit_mode or '').strip().lower()
    if clean_mode in {'band_4', 'very_hard'}:
        return 4, DIFFICULTY_BAND_LABELS_VI[4]
    if clean_mode in {'band_3', 'advanced', 'hard'}:
        return 3, DIFFICULTY_BAND_LABELS_VI[3]
    if clean_mode in {'band_2', 'medium'}:
        return 2, DIFFICULTY_BAND_LABELS_VI[2]
    if clean_mode in {'band_1', 'easy'}:
        return 1, DIFFICULTY_BAND_LABELS_VI[1]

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

    if mastery_score < 42 and band > 2:
        band = 2
    return band, DIFFICULTY_BAND_LABELS_VI[band]


def _hash_stem(text: str) -> str:
    norm = ' '.join(text.strip().lower().split())
    return hashlib.sha256(norm.encode('utf-8')).hexdigest()[:24]


def _fmt_num_vi(val: float | int) -> tuple[str, list[str]]:
    """Trả về chuỗi số chuẩn tiếng Việt (dấu phẩy thập phân) và danh sách các biến thể chấp nhận được."""
    if isinstance(val, int) or abs(val - round(val)) < 1e-9:
        iv = int(round(val))
        return str(iv), [str(iv)]
    rounded = round(float(val), 2)
    if abs(rounded * 10 - round(rounded * 10)) < 1e-9:
        dot_s = f'{rounded:.1f}'
    else:
        dot_s = f'{rounded:.2f}'.rstrip('0').rstrip('.')
    comma_s = dot_s.replace('.', ',')
    return comma_s, list(dict.fromkeys([comma_s, dot_s]))


def _pack_options_with_misconceptions(
    correct_opt: str,
    correct_why: str,
    distractors: list[tuple[str, str]],
    rng: random.Random,
) -> tuple[list[str], int, list[str]]:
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


def _build_part2_item(
    *,
    archetype_id: str,
    subject_code: str,
    grade_band: str,
    topic_id: str,
    topic_title_vi: str,
    band: int,
    stem: str,
    locked_tokens: tuple[str, ...],
    statements: list[TrueFalseStatement],
    key_formula_vi: str,
    rng: random.Random,
) -> VerifiedExamItem:
    band_eff = max(2, band)
    pattern_ok = '-'.join('Đ' if s.is_true else 'S' for s in statements)
    step_lines = [
        f"Ý {s.key}) {'ĐÚNG' if s.is_true else 'SAI'} — {s.explanation_vi}"
        for s in statements
    ]
    wrong_1 = '-'.join(('S' if i == 2 else ('Đ' if s.is_true else 'S')) for i, s in enumerate(statements))
    wrong_2 = '-'.join(('S' if i == 3 else ('Đ' if s.is_true else 'S')) for i, s in enumerate(statements))
    wrong_3 = '-'.join(('S' if s.is_true else 'Đ') for s in statements)
    opts, c_idx, whys = _pack_options_with_misconceptions(
        pattern_ok,
        'Chính xác cả 4 mệnh đề (1,0 điểm trọn vẹn Phần II)!',
        [
            (wrong_1, f"Bị lừa ở mệnh đề c): {statements[2].explanation_vi}"),
            (wrong_2, f"Bị lừa ở mệnh đề d): {statements[3].explanation_vi}"),
            (wrong_3, 'Nhầm ngược dấu/bản chất công thức ở các mệnh đề cốt lõi.'),
        ],
        rng,
    )
    compact_code = pattern_ok.replace('-', '')
    return VerifiedExamItem(
        archetype_id=archetype_id,
        blueprint_source='gdpt2018_3part_solver',
        subject_code=subject_code,
        grade_band=grade_band,
        topic_id=topic_id,
        topic_title_vi=topic_title_vi,
        difficulty_band=band_eff,
        difficulty_label_vi=DIFFICULTY_BAND_LABELS_VI[band_eff],
        prompt=stem,
        locked_tokens=locked_tokens,
        options=opts,
        correct_index=c_idx,
        option_misconceptions_vi=whys,
        step_by_step_fix_vi='\n'.join(step_lines),
        key_formula_vi=key_formula_vi,
        content_hash=_hash_stem(stem + pattern_ok),
        exam_part=2,
        exam_part_label_vi=EXAM_PART_LABELS_VI[2],
        question_format='true_false_4',
        statements=tuple(statements),
        short_answer_canonical=compact_code,
        accepted_answers=(pattern_ok, compact_code, compact_code.lower()),
    )


def _build_part3_short_item(
    *,
    archetype_id: str,
    subject_code: str,
    grade_band: str,
    topic_id: str,
    topic_title_vi: str,
    band: int,
    stem: str,
    locked_tokens: tuple[str, ...],
    answer_val: float | int,
    unit_hint_vi: str,
    trap_distractors: list[tuple[str, str]],
    step_by_step_fix_vi: str,
    key_formula_vi: str,
    rng: random.Random,
    is_review_topic: bool = False,
) -> VerifiedExamItem:
    band_eff = max(3 if is_review_topic else 2, band)
    canon_str, accepted_list = _fmt_num_vi(answer_val)
    opts, c_idx, whys = _pack_options_with_misconceptions(
        canon_str,
        f'Chính xác tuyệt đối: đáp số Phần III là {canon_str}.',
        trap_distractors,
        rng,
    )
    return VerifiedExamItem(
        archetype_id=archetype_id,
        blueprint_source='gdpt2018_3part_solver',
        subject_code=subject_code,
        grade_band=grade_band,
        topic_id=topic_id,
        topic_title_vi=topic_title_vi,
        difficulty_band=band_eff,
        difficulty_label_vi=DIFFICULTY_BAND_LABELS_VI[band_eff],
        prompt=stem,
        locked_tokens=locked_tokens,
        options=opts,
        correct_index=c_idx,
        option_misconceptions_vi=whys,
        step_by_step_fix_vi=step_by_step_fix_vi,
        key_formula_vi=key_formula_vi,
        content_hash=_hash_stem(stem),
        exam_part=3,
        exam_part_label_vi=EXAM_PART_LABELS_VI[3],
        question_format='short_answer',
        is_review_topic=is_review_topic,
        short_answer_canonical=canon_str,
        accepted_answers=tuple(accepted_list),
        short_answer_unit_hint_vi=unit_hint_vi,
    )


def solve_verified_archetype_item(
    *,
    subject_code: str,
    grade_band: str,
    difficulty_band: int,
    rng: random.Random,
    exam_part: int = 1,
    current_month: int | None = None,
    force_review_old_topic: bool = False,
) -> VerifiedExamItem:
    """Bộ giải xác định Python chuẩn Đề Tốt nghiệp THPT mới (GDPT 2018 — đủ 3 Phần I, II, III):
    - Bám sát tiến độ tháng thực tế trên trường (VD Tháng 12 Lớp 12: Vectơ không gian & Oxyz, Mẫu số liệu ghép nhóm).
    - Khi ôn lại chuyên đề cũ (force_review_old_topic=True), tự động khóa độ khó >= Bậc 3 (Vận dụng / Vận dụng cao)."""

    subj = normalize_subject_code(subject_code)
    grade = normalize_grade_band(grade_band)
    part = exam_part if exam_part in {1, 2, 3} else 1
    month = current_month if current_month is not None else datetime.now(timezone.utc).month
    band = max(1, min(4, int(difficulty_band)))
    if force_review_old_topic and band < 3:
        band = 3
    band_label = DIFFICULTY_BAND_LABELS_VI[band]

    # ==================== PHẦN II: ĐÚNG / SAI 4 MỆNH ĐỀ a), b), c), d) ====================
    if part == 2:
        if subj == 'TOAN':
            if grade == 'Lớp 12':
                # Chuẩn tiến độ Tháng 12 Lớp 12: UAV khảo sát trong Hệ trục tọa độ không gian Oxyz
                ax, ay, az = rng.randint(1, 4), rng.randint(-3, 3), rng.randint(2, 6)
                dx, dy, dz = rng.choice([2, -2, 3]), rng.choice([3, -3, 6]), rng.choice([6, 2, -6])
                if (dx, dy, dz) in {(2, 3, 6), (-2, 3, 6), (2, -3, 6), (3, 6, 2), (2, 6, -3)}:
                    pass
                else:
                    dx, dy, dz = 2, -3, 6
                bx, by, bz = ax + dx, ay + dy, az + dz
                ab_len = int(round(math.sqrt(dx * dx + dy * dy + dz * dz)))
                # Trọng tâm G của tam giác OAB
                gx_3 = ax + bx
                gy_3 = ay + by
                gz_3 = az + bz
                c_true = rng.choice([True, False])
                shown_hx, shown_hy, shown_hz = (bx, by, 0) if c_true else (0, 0, bz)
                d_true = rng.choice([True, False])
                # Điểm M thuộc (Oxy) sao cho |MA + 2MB| nhỏ nhất chính là hình chiếu của tâm tỉ cự I lên (Oxy): x_I = (ax + 2bx)/3
                ix_num = ax + 2 * bx
                iy_num = ay + 2 * by
                stem = (
                    f'Trong không gian Oxyz (đơn vị trên mỗi trục là mét), một thiết bị bay khảo sát di chuyển thẳng '
                    f'từ vị trí A({ax}; {ay}; {az}) đến vị trí B({bx}; {by}; {bz}), mặt đất là mặt phẳng (Oxy). '
                    f'Xét tính đúng sai của các mệnh đề sau:'
                )
                stmts = [
                    TrueFalseStatement(
                        'a',
                        f'Vectơ độ dịch chuyển từ A đến B có tọa độ là AB = ({dx}; {dy}; {dz}).',
                        True,
                        f'AB = (x_B - x_A; y_B - y_A; z_B - z_A) = ({bx}-({ax}); {by}-({ay}); {bz}-{az}) = ({dx}; {dy}; {dz}).',
                    ),
                    TrueFalseStatement(
                        'b',
                        f'Khoảng cách thẳng giữa hai vị trí A và B bằng {ab_len + 2} mét.',
                        False,
                        f'Độ dài thật AB = √(({dx})² + ({dy})² + ({dz})²) = {ab_len} m (không phải {ab_len + 2} m!).',
                    ),
                    TrueFalseStatement(
                        'c',
                        f'Hình chiếu vuông góc H của thiết bị tại B lên mặt đất (Oxy) có tọa độ H({shown_hx}; {shown_hy}; {shown_hz}).',
                        c_true,
                        f'Chiếu vuông góc lên mặt phẳng (Oxy) thì giữ nguyên x, y và cho cao độ z = 0 ⇒ H({bx}; {by}; 0).',
                    ),
                    TrueFalseStatement(
                        'd',
                        f'Điểm M(x; y; 0) trên mặt đất làm cho |MA + 2MB| đạt giá trị nhỏ nhất thỏa mãn 3x + 3y = {ix_num + iy_num if d_true else ix_num + iy_num + 3}.',
                        d_true,
                        f'Gọi I là tâm tỉ cự thỏa IA + 2IB = 0 ⇒ x_I = (x_A + 2x_B)/3 = {ix_num}/3, y_I = {iy_num}/3. '
                        f'|MA + 2MB| = 3·MI nhỏ nhất khi M là hình chiếu của I lên (Oxy) ⇒ 3x + 3y = {ix_num + iy_num}.',
                    ),
                ]
                return _build_part2_item(
                    archetype_id='gdpt2018_toan12_oxyz_tf4',
                    subject_code='TOAN',
                    grade_band=grade,
                    topic_id='toan12_vecto_khong_gian_oxyz',
                    topic_title_vi='Vectơ & Hệ trục tọa độ không gian Oxyz (Tháng 12)',
                    band=band,
                    stem=stem,
                    locked_tokens=(f'A({ax}; {ay}; {az})', f'B({bx}; {by}; {bz})'),
                    statements=stmts,
                    key_formula_vi='Chiếu lên (Oxy) cho z=0; tâm tỉ cự |MA + kMB| = |1+k|·MI nhỏ nhất khi M là hình chiếu của I.',
                    rng=rng,
                )

            # Lớp 10 / Lớp 11 Phần II Toán
            u1 = rng.randint(3, 8)
            d_step = rng.randint(2, 5)
            u5 = u1 + 4 * d_step
            s10 = 5 * (2 * u1 + 9 * d_step)
            stem = (
                f'Một rạp hát thiết kế khu ghế ngồi theo quy luật cấp số cộng: hàng thứ nhất có u₁ = {u1} ghế, '
                f'mỗi hàng sau nhiều hơn hàng trước d = {d_step} ghế. Xét tính đúng sai của 4 mệnh đề:'
            )
            stmts = [
                TrueFalseStatement('a', f'Số ghế ở hàng thứ 5 là {u5} ghế.', True, f'u₅ = u₁ + 4d = {u1} + 4·{d_step} = {u5}.'),
                TrueFalseStatement('b', f'Hiệu số ghế giữa hàng thứ 8 và hàng thứ 3 bằng {6 * d_step} ghế.', False, f'u₈ - u₃ = 5d = {5 * d_step} ghế (nhầm thành 6d!).'),
                TrueFalseStatement('c', f'Tổng số ghế của 10 hàng đầu tiên là {s10} ghế.', True, f'S₁₀ = 10·(2·{u1} + 9·{d_step})/2 = {s10} ghế.'),
                TrueFalseStatement('d', f'Nếu tổng ngân sách đủ lắp tối đa {s10 + u1 + 10 * d_step - 1} ghế thì lắp trọn vẹn được 11 hàng.', False, f'Tổng 11 hàng cần S₁₁ = S₁₀ + u₁₁ = {s10 + u1 + 10 * d_step} ghế nên chưa đủ lắp hàng 11.'),
            ]
            return _build_part2_item(
                archetype_id='gdpt2018_toan11_csc_tf4',
                subject_code='TOAN',
                grade_band=grade,
                topic_id='toan11_day_so_cap_so',
                topic_title_vi='Dãy số & Cấp số thực tế (Phần II Đúng/Sai)',
                band=band,
                stem=stem,
                locked_tokens=(str(u1), str(d_step)),
                statements=stmts,
                key_formula_vi='uₙ = u₁ + (n-1)d; uₘ - uₖ = (m-k)d; Sₙ = n[2u₁ + (n-1)d]/2.',
                rng=rng,
            )

        if subj == 'VAT_LY':
            length_m = rng.choice([0.4, 0.5, 0.8])
            current_a = rng.randint(4, 10)
            b_tesla = rng.choice([0.2, 0.5])
            f_max = round(b_tesla * current_a * length_m, 2)
            f_30 = round(f_max * 0.5, 2)
            stem = (
                f'Một đoạn dây dẫn thẳng dài L = {length_m} m mang dòng điện không đổi I = {current_a} A đặt trong từ trường đều '
                f'có độ lớn cảm ứng từ B = {b_tesla} T. Xét tính đúng sai của 4 mệnh đề sau:'
            )
            stmts = [
                TrueFalseStatement('a', 'Vectơ lực từ F luôn vuông góc với cả dây dẫn và vectơ cảm ứng từ B (khi sin α ≠ 0).', True, 'Theo quy tắc bàn tay trái, F vuông góc mặt phẳng chứa I và B.'),
                TrueFalseStatement('b', 'Khi đặt dây dẫn song song với các đường sức từ thì lực từ đạt giá trị cực đại.', False, 'Song song thì α = 0° hoặc 180° ⇒ sin α = 0 ⇒ lực từ F = 0!'),
                TrueFalseStatement('c', f'Khi dây dẫn vuông góc với đường sức từ, lực từ tác dụng lên dây bằng {f_max} N.', True, f'F_max = B·I·L·sin(90°) = {b_tesla}·{current_a}·{length_m} = {f_max} N.'),
                TrueFalseStatement('d', f'Khi dây dẫn hợp với vectơ B góc 30°, độ lớn lực từ bằng {round(f_max * 0.87, 2)} N.', False, f'Với α = 30°, sin(30°) = 0,5 ⇒ F = {f_30} N (bẫy nhầm sin 30° với cos 30°!).'),
            ]
            return _build_part2_item(
                archetype_id='gdpt2018_ly12_luctu_tf4',
                subject_code='VAT_LY',
                grade_band=grade,
                topic_id='ly12_tu_truong',
                topic_title_vi='Từ trường & Lực từ F = B·I·L·sin(α) (Tháng 12)',
                band=band,
                stem=stem,
                locked_tokens=(f'{length_m} m', f'{current_a} A', f'{b_tesla} T'),
                statements=stmts,
                key_formula_vi='Lực từ F = B·I·L·sin(α), trong đó α = (B, I).',
                rng=rng,
            )

        # Hóa / Anh / Sinh Phần II Đúng-Sai
        mol_este = rng.choice([0.1, 0.15, 0.2])
        m_este = round(mol_este * 136, 2)
        mol_naoh_real = round(2 * mol_este, 2)
        m_water = round(mol_este * 18, 2)
        stem = (
            f'Đun nóng hoàn toàn {m_este} gam phenyl axetat (CH₃COOC₆H₅, M = 136) với dung dịch NaOH dư. '
            f'Xét tính đúng sai của 4 mệnh đề sau:'
        )
        stmts = [
            TrueFalseStatement('a', f'Số mol phenyl axetat ban đầu bằng {mol_este} mol.', True, f'n = {m_este} / 136 = {mol_este} mol.'),
            TrueFalseStatement('b', 'Sản phẩm hữu cơ thu được gồm muối natri axetat và ancol benzylic.', False, 'CH₃COOC₆H₅ là este của phenol ⇒ sinh CH₃COONa + C₆H₅ONa + H₂O, KHÔNG sinh ancol!'),
            TrueFalseStatement('c', f'Số mol NaOH tối đa đã tham gia phản ứng là {mol_naoh_real} mol.', True, f'Este phenol phản ứng tỉ lệ 1:2 với NaOH ⇒ n_NaOH = 2 × {mol_este} = {mol_naoh_real} mol.'),
            TrueFalseStatement('d', f'Khối lượng nước sinh ra sau phản ứng là {round(2 * m_water, 2)} gam.', False, f'Tỉ lệ n_H₂O = n_este = {mol_este} mol ⇒ m_H₂O = {m_water} gam (nhầm nhân đôi số mol nước!).'),
        ]
        return _build_part2_item(
            archetype_id='gdpt2018_hoa12_estephenol_tf4',
            subject_code=subj if subj in {'HOA_HOC', 'SINH_HOC', 'TIENG_ANH'} else 'HOA_HOC',
            grade_band=grade,
            topic_id='hoa12_este_nang_cao',
            topic_title_vi='Xà phòng hóa Este của Phenol (Phần II Đúng/Sai)',
            band=band,
            stem=stem,
            locked_tokens=(f'{m_este} gam', '136'),
            statements=stmts,
            key_formula_vi='CH₃COOC₆H₅ + 2NaOH → CH₃COONa + C₆H₅ONa + H₂O.',
            rng=rng,
        )

    # ==================== PHẦN III: TRẢ LỜI NGẮN (TỰ TÍNH & ĐIỀN ĐÁP SỐ) ====================
    if part == 3:
        if subj == 'TOAN':
            if grade == 'Lớp 12' and not force_review_old_topic:
                # Cực trị Vectơ không gian Oxyz (Tháng 12) hoặc Khoảng tứ phân vị mẫu ghép nhóm
                variant = rng.choice(['oxyz_barycenter', 'grouped_iqr'])
                if variant == 'oxyz_barycenter':
                    ax, ay, az = rng.randint(1, 5), rng.randint(-4, 4), rng.randint(2, 6)
                    k = rng.choice([2, 3])
                    # Chọn bx, by sao cho (ax + k*bx) chia hết cho (1+k) để ra số đẹp hoặc phần mười chuẩn
                    qx = rng.randint(-3, 5)
                    qy = rng.randint(-3, 5)
                    bx = ((1 + k) * qx - ax)
                    by = ((1 + k) * qy - ay)
                    bz = rng.randint(1, 7)
                    # M(x; y; 0) thuộc (Oxy) để |MA + k*MB| nhỏ nhất => M là hình chiếu của I((ax+k*bx)/(1+k); (ay+k*by)/(1+k); ...) lên (Oxy) => M(qx; qy; 0)
                    ans_val = 2 * qx + qy
                    wrong_mid = round(2 * ((ax + bx) / 2) + ((ay + by) / 2), 1)
                    stem = (
                        f'Trong không gian Oxyz, cho hai điểm A({ax}; {ay}; {az}) và B({bx}; {by}; {bz}). '
                        f'Điểm M(a; b; 0) thuộc mặt phẳng (Oxy) sao cho độ dài vectơ |MA + {k}MB| đạt giá trị nhỏ nhất. '
                        f'Tính giá trị biểu thức P = 2a + b.'
                    )
                    return _build_part3_short_item(
                        archetype_id='gdpt2018_toan12_oxyz_min_vec_p3',
                        subject_code='TOAN',
                        grade_band=grade,
                        topic_id='toan12_vecto_khong_gian_oxyz',
                        topic_title_vi='Cực trị Vectơ trong không gian Oxyz (Phần III)',
                        band=max(3, band),
                        stem=stem,
                        locked_tokens=(f'A({ax}; {ay}; {az})', f'B({bx}; {by}; {bz})', f'{k}MB'),
                        answer_val=ans_val,
                        unit_hint_vi='Nhập số nguyên chính xác (VD: 7 hoặc -4)',
                        trap_distractors=[
                            (str(wrong_mid).replace('.', ','), 'Lỗi lấy trung điểm của AB thay vì tâm tỉ cự I thỏa IA + k·IB = 0!'),
                            (str(qx + qy), 'Lỗi tính a + b thay vì P = 2a + b.'),
                            (str(-ans_val), 'Lỗi đổi ngược dấu tọa độ tâm tỉ cự I.'),
                        ],
                        step_by_step_fix_vi=(
                            f'Bước 1: Gọi I là điểm thỏa IA + {k}IB = 0 ⇒ x_I = ({ax} + {k}·({bx}))/{1+k} = {qx}; y_I = ({ay} + {k}·({by}))/{1+k} = {qy}.\n'
                            f'Bước 2: |MA + {k}MB| = {1+k}·MI đạt GTNN khi M là hình chiếu vuông góc của I lên (Oxy) ⇒ M({qx}; {qy}; 0).\n'
                            f'Bước 3: P = 2·({qx}) + ({qy}) = {ans_val}.'
                        ),
                        key_formula_vi='Tâm tỉ cự: |MA + kMB| = (1+k)·MI nhỏ nhất khi M là hình chiếu vuông góc của I lên mặt phẳng.',
                        rng=rng,
                    )

                # Mẫu số liệu ghép nhóm (Chương III Toán 12 — Tháng 12): Tính khoảng tứ phân vị ΔQ = Q3 - Q1
                f1, f2, f3, f4 = 5, 10, 15, 10  # N = 40 -> N/4 = 10, 3N/4 = 30
                start_val = rng.choice([10, 20, 30])
                w = 10
                # Nhóm 1: [s, s+10) f=5; Nhóm 2: [s+10, s+20) f=10 (cf=15) -> Q1 = (s+10) + ((10-5)/10)*10 = s + 15
                # Nhóm 3: [s+20, s+30) f=15 (cf=30) -> Q3 = (s+20) + ((30-15)/15)*10 = s + 30 => ΔQ = 15 (biến thiên tần số để ra thập phân!)
                f2_var = rng.choice([8, 10, 12])
                f3_var = 25 - f2_var  # N = 5 + f2_var + f3_var + 10 = 40
                # Q1 ở nhóm 2 [s+10; s+20): Q1 = (s+10) + ((10 - 5) / f2_var) * 10 = s + 10 + 50/f2_var
                # 3N/4 = 30; cf trước nhóm 3 = 5 + f2_var; cf sau nhóm 3 = 30 => Q3 = s + 30!
                q1 = (start_val + 10) + 50.0 / f2_var
                q3 = float(start_val + 30)
                dq = round(q3 - q1, 2)
                stem = (
                    f'Khảo sát thời gian tự học buổi tối (phút) của 40 học sinh Lớp 12 thu được mẫu số liệu ghép nhóm: '
                    f'[{start_val}; {start_val+w}): 5 học sinh; [{start_val+w}; {start_val+2*w}): {f2_var} học sinh; '
                    f'[{start_val+2*w}; {start_val+3*w}): {f3_var} học sinh; [{start_val+3*w}; {start_val+4*w}): 10 học sinh. '
                    f'Tính khoảng tứ phân vị ΔQ của mẫu số liệu ghép nhóm trên (làm tròn đến hàng phần trăm nếu lẻ).'
                )
                canon_dq, _ = _fmt_num_vi(dq)
                return _build_part3_short_item(
                    archetype_id='gdpt2018_toan12_grouped_iqr_p3',
                    subject_code='TOAN',
                    grade_band=grade,
                    topic_id='toan12_thong_ke_ghep_nhom',
                    topic_title_vi='Khoảng tứ phân vị ΔQ mẫu số liệu ghép nhóm (Tháng 12)',
                    band=max(3, band),
                    stem=stem,
                    locked_tokens=('40 học sinh', str(f2_var), str(f3_var)),
                    answer_val=dq,
                    unit_hint_vi='Nhập số thập phân (dấu phẩy hoặc chấm, VD: 13,75)',
                    trap_distractors=[
                        ('40', 'Lỗi nhầm Khoảng biến thiên R = 40 với Khoảng tứ phân vị ΔQ = Q₃ - Q₁!'),
                        ('20', 'Lỗi lấy hiệu trung điểm hai nhóm thay vì công thức nội suy tứ phân vị ghép nhóm.'),
                        (_fmt_num_vi(round(q1, 2))[0], 'Lỗi mới tính Q₁ mà quên lấy Q₃ - Q₁!'),
                    ],
                    step_by_step_fix_vi=(
                        f'Bước 1: Cỡ mẫu n = 40 ⇒ n/4 = 10 (thuộc nhóm [{start_val+w}; {start_val+2*w})) ⇒ Q₁ = {start_val+w} + [(10 - 5)/{f2_var}]·10 = {round(q1, 2)}.\n'
                        f'Bước 2: 3n/4 = 30 trùng đúng tần số tích lũy cuối nhóm [{start_val+2*w}; {start_val+3*w}) ⇒ Q₃ = {int(q3)}.\n'
                        f'Bước 3: ΔQ = Q₃ - Q₁ = {canon_dq}.'
                    ),
                    key_formula_vi='Qₖ = uₘ + [(k·n/4 - C) / nₘ] · (uₘ₊₁ - uₘ); ΔQ = Q₃ - Q₁.',
                    rng=rng,
                )

            # Ôn tập chủ đề cũ (Tiệm cận xiên tham số m tạo tam giác diện tích S — BẮT BUỘC Vận dụng band >= 3!)
            m_val = rng.choice([2, 4, 6, 8])
            area_s = (m_val * m_val) // 2
            stem = (
                f'[Ôn tập Nâng cao] Biết đồ thị hàm số y = [x² + (m + 1)x + 5] / (x + 1) (với m > 0) '
                f'có đường tiệm cận xiên tạo với hai trục tọa độ Ox, Oy một tam giác có diện tích bằng {area_s}. '
                f'Tìm giá trị của tham số m.'
            )
            return _build_part3_short_item(
                archetype_id='gdpt2018_toan12_oblique_asymptote_param_p3',
                subject_code='TOAN',
                grade_band=grade,
                topic_id='toan12_tiem_can_nang_cao',
                topic_title_vi='Tiệm cận xiên chứa tham số & Diện tích tam giác (Vận dụng)',
                band=max(3, band),
                stem=stem,
                locked_tokens=('(m + 1)x', str(area_s)),
                answer_val=m_val,
                unit_hint_vi='Nhập giá trị dương của m',
                trap_distractors=[
                    (str(area_s), f'Lỗi quên công thức diện tích tam giác vuông S = 1/2·OA·OB (quên nhân 2 và khai căn)!'),
                    (str(m_val // 2), 'Lỗi chia đôi thay vì giải 1/2·m² = S.'),
                    (str(m_val + 1), 'Lỗi nhầm hệ số (m + 1) trên tử số là tung độ góc của tiệm cận xiên!'),
                ],
                step_by_step_fix_vi=(
                    f'Bước 1: Chia đa thức y = x + m + (5 - m)/(x + 1) ⇒ Tiệm cận xiên d: y = x + m (khi m ≠ 5).\n'
                    f'Bước 2: d cắt Ox tại A(-m; 0), cắt Oy tại B(0; m) ⇒ S_OAB = 1/2·|m|·|m| = m²/2 = {area_s}.\n'
                    f'Bước 3: Với m > 0 ⇒ m = √(2·{area_s}) = {m_val}.'
                ),
                key_formula_vi='Chia tử cho mẫu tìm TCX y = ax + b; diện tích tam giác với 2 trục là S = b² / (2|a|).',
                rng=rng,
                is_review_topic=True,
            )

        # Lý / Hóa / Anh Phần III Trả lời ngắn
        t1_c = 27
        p1_atm = rng.choice([2.0, 2.5, 3.0])
        t2_c = rng.choice([87, 127, 177])
        p2_ans = round(p1_atm * (t2_c + 273) / (t1_c + 273), 2)
        stem = (
            f'Một bình kín thể tích không đổi chứa khí lý tưởng ở nhiệt độ {t1_c}°C, áp suất {p1_atm} atm. '
            f'Khi nung nóng khí trong bình tới {t2_c}°C thì áp suất khí bằng bao nhiêu atm (làm tròn đến hàng phần trăm)?'
        )
        return _build_part3_short_item(
            archetype_id='gdpt2018_ly12_isochoric_p3',
            subject_code=subj if subj == 'VAT_LY' else 'VAT_LY',
            grade_band=grade,
            topic_id='ly12_khi_ly_tuong',
            topic_title_vi='Định luật Charles & Đổi nhiệt độ Kelvin (Phần III)',
            band=max(3, band),
            stem=stem,
            locked_tokens=(f'{t1_c}°C', f'{p1_atm} atm', f'{t2_c}°C'),
            answer_val=p2_ans,
            unit_hint_vi='Nhập áp suất theo đơn vị atm (VD: 2,4)',
            trap_distractors=[
                (_fmt_num_vi(round(p1_atm * t2_c / t1_c, 2))[0], 'Lỗi kinh điển: lấy tỉ số trực tiếp độ Celsius mà quên cộng 273 sang Kelvin!'),
                (_fmt_num_vi(round(p1_atm * (t1_c + 273) / (t2_c + 273), 2))[0], 'Lỗi nghịch đảo tỉ lệ p₂/p₁ = T₁/T₂.'),
                (str(t2_c + 273), 'Mới tính T₂(K) mà chưa nhân p₁/T₁.'),
            ],
            step_by_step_fix_vi=(
                f'Bước 1: Đổi sang Kelvin: T₁ = {t1_c} + 273 = 300 K; T₂ = {t2_c} + 273 = {t2_c + 273} K.\n'
                f'Bước 2: Đẳng tích p₂ = p₁·(T₂/T₁) = {p1_atm}×({t2_c + 273}/300) = {p2_ans} atm.'
            ),
            key_formula_vi='Đẳng tích V = const: p₁/T₁ = p₂/T₂ với T(K) = t(°C) + 273.',
            rng=rng,
        )

    # ==================== PHẦN I: TRẮC NGHIỆM 4 LỰA CHỌN (BÁM SÁT THÁNG THỰC TẾ & NÂNG KHÓ BÀI ÔN CŨ) ====================
    if subj == 'TOAN':
        if grade == 'Lớp 10':
            # Tháng 12 Lớp 10: Tích vô hướng hai vectơ lực thực tế & Định lý Côsin (KHÔNG ra đỉnh parabol nhẩm 1 dòng!)
            f1 = rng.choice([6, 8, 10])
            f2 = rng.choice([6, 10, 12])
            deg = rng.choice([60, 120])
            cos_v = 0.5 if deg == 60 else -0.5
            res_sq = int(round(f1 * f1 + f2 * f2 + 2 * f1 * f2 * cos_v))
            res_str = f'√{res_sq} N' if math.isqrt(res_sq) ** 2 != res_sq else f'{math.isqrt(res_sq)} N'
            wrong_cosine_minus = int(round(f1 * f1 + f2 * f2 - 2 * f1 * f2 * cos_v))
            wrong_str = f'√{wrong_cosine_minus} N' if math.isqrt(wrong_cosine_minus) ** 2 != wrong_cosine_minus else f'{math.isqrt(wrong_cosine_minus)} N'
            stem = (
                f'Hai lực đồng quy F₁, F₂ cùng tác dụng vào một vật tại điểm O với độ lớn |F₁| = {f1} N, |F₂| = {f2} N '
                f'và góc hợp bởi hai vectơ (F₁, F₂) = {deg}°. Độ lớn hợp lực |F₁ + F₂| bằng:'
            )
            opts, c_idx, whys = _pack_options_with_misconceptions(
                res_str,
                f'Chính xác: |F₁ + F₂|² = F₁² + F₂² + 2·F₁·F₂·cos({deg}°) = {res_sq} ⇒ |F₁ + F₂| = {res_str}.',
                [
                    (wrong_str, f'Lỗi nhầm dấu cộng thành dấu trừ của định lý Côsin cạnh đối diện: bình phương TỔNG hai vectơ phải là + 2·F₁·F₂·cos({deg}°)!'),
                    (f'{res_sq} N', f'Lỗi quên khai căn bậc hai của |F₁ + F₂|² = {res_sq}!'),
                    (f'{f1 + f2} N', 'Lỗi cộng đại số độ lớn hai lực không cùng phương.'),
                ],
                rng,
            )
            return VerifiedExamItem(
                archetype_id=f'gdpt2018_toan10_vector_force_b{band}',
                blueprint_source='gdpt2018_3part_solver',
                subject_code='TOAN',
                grade_band=grade,
                topic_id='toan10_vecto_tich_vo_huong',
                topic_title_vi='Tổng hai vectơ lực & Tích vô hướng (Tháng 12)',
                difficulty_band=max(2, band),
                difficulty_label_vi=DIFFICULTY_BAND_LABELS_VI[max(2, band)],
                prompt=stem,
                locked_tokens=(f'{f1} N', f'{f2} N', f'{deg}°'),
                options=opts,
                correct_index=c_idx,
                option_misconceptions_vi=whys,
                step_by_step_fix_vi=f'Bước 1: Bình phương vô hướng |F₁ + F₂|² = |F₁|² + |F₂|² + 2|F₁||F₂|cos({deg}°).\nBước 2: |F₁ + F₂|² = {res_sq} ⇒ |F₁ + F₂| = {res_str}.',
                key_formula_vi='|a + b|² = |a|² + |b|² + 2|a|·|b|·cos(a, b) (cẩn thận dấu + khác định lý Côsin!).',
                content_hash=_hash_stem(stem),
            )

        if grade == 'Lớp 11':
            # Tháng 12 Lớp 11: Giới hạn dạng vô định 0/0 chứa căn hoặc Hàm số liên tục chứa tham số m
            x0 = rng.randint(2, 5)
            k_add = x0 * x0 - x0  # √(x + k_add) tại x = x0 bằng x0!
            # lim_{x->x0} [√(x + k_add) - x0] / (x - x0) = 1 / (2*x0)
            # Hoặc để hàm liên tục tại x = x0 thì m = 1 / (2*x0) -> nhân 2*x0*a lên cho đẹp!
            mult = 2 * x0 * rng.randint(2, 5)
            ans_lim = mult // (2 * x0)
            stem = (
                f'Để hàm số f(x) = {mult}·[√(x + {k_add}) - {x0}] / (x - {x0}) khi x ≠ {x0} và f({x0}) = m '
                f'liên tục tại điểm x₀ = {x0}, giá trị của tham số m bằng:'
            )
            opts, c_idx, whys = _pack_options_with_misconceptions(
                str(ans_lim),
                f'Chính xác: Nhân liên hợp rút gọn (x - {x0}), giới hạn khi x → {x0} là {mult} / (2·{x0}) = {ans_lim}.',
                [
                    (str(mult // x0), f'Lỗi quên hệ số 2 dưới mẫu liên hợp (√A + {x0} = 2·{x0} chứ không phải {x0}!)'),
                    ('0', 'Lỗi thay trực tiếp x = x₀ ra dạng vô định 0/0 rồi kết luận bằng 0!'),
                    (str(2 * ans_lim + 1), 'Lỗi cộng nhầm hằng số khi nhân lượng liên hợp.'),
                ],
                rng,
            )
            return VerifiedExamItem(
                archetype_id=f'gdpt2018_toan11_limit_continuity_b{band}',
                blueprint_source='gdpt2018_3part_solver',
                subject_code='TOAN',
                grade_band=grade,
                topic_id='toan11_gioi_han_lien_tuc',
                topic_title_vi='Giới hạn dạng 0/0 & Hàm số liên tục chứa tham số (Tháng 12)',
                difficulty_band=max(2, band),
                difficulty_label_vi=DIFFICULTY_BAND_LABELS_VI[max(2, band)],
                prompt=stem,
                locked_tokens=(str(mult), str(k_add), str(x0)),
                options=opts,
                correct_index=c_idx,
                option_misconceptions_vi=whys,
                step_by_step_fix_vi=(
                    f'Bước 1: Nhân tử và mẫu với lượng liên hợp [√(x + {k_add}) + {x0}], khử nhân tử (x - {x0}).\n'
                    f'Bước 2: lim(x→{x0}) f(x) = {mult} / ({x0} + {x0}) = {ans_lim} ⇒ m = {ans_lim}.'
                ),
                key_formula_vi='Hàm liên tục tại x₀ ⇔ lim(x→x₀) f(x) = f(x₀); khử dạng 0/0 chứa căn bằng nhân liên hợp.',
                content_hash=_hash_stem(stem),
            )

        # ==================== LỚP 12 TOÁN (THÁNG 12: VECTƠ KHÔNG GIAN OXYZ & ÔN BÀI CŨ NÂNG CAO) ====================
        if force_review_old_topic or (month not in {11, 12} and band >= 3 and rng.random() < 0.35):
            # ÔN TẬP CHỦ ĐỀ CŨ (Hàm số / Tiệm cận) -> BẮT BUỘC NÂNG LÊN VẬN DỤNG (Đếm tổng số đường tiệm cận hàm chứa căn + nghiệm bội mẫu!)
            r1 = rng.choice([1, 2])
            r2 = rng.choice([3, 4, 5])
            # Xét y = (√(x² + c) - num_val) / [(x - r1)(x - r2)] sao cho x = r1 làm tử = 0 (triệt tiêu đơn -> hết TCĐ tại r1!), x = r2 không làm tử = 0 -> 1 TCĐ x = r2, và lim x->+∞ = 0, lim x->-∞ = 0 -> 1 TCN y = 0 => Tổng 2 tiệm cận!
            # Chọn c sao cho r1² + c là số chính phương! Ví dụ r1 = 3, c = 16 -> √25 = 5; hoặc r1 = 4, c = 9 -> √25 = 5
            r1, c_rad, root_val = rng.choice([(3, 16, 5), (4, 9, 5), (5, 144, 13), (6, 64, 10)])
            r2 = rng.choice([x for x in [-2, -1, 1, 2] if abs(x) != r1])
            sum_r = r1 + r2
            prod_r = r1 * r2
            b_mid = f'- {sum_r}x' if sum_r >= 0 else f'+ {abs(sum_r)}x'
            c_end = f'+ {prod_r}' if prod_r >= 0 else f'- {abs(prod_r)}'
            # Tử: √(x² + c_rad) - root_val: TXĐ là R!
            # Khi x -> ±∞: bậc tử là 1, bậc mẫu là 2 => lim y = 0 => ĐÚNG 1 TCN y = 0!
            # Mẫu = (x - r1)(x - r2) có 2 nghiệm r1 và r2 (|r2| != r1).
            # Tại x = r1: tử = 0 (nghiệm đơn vì đạo hàm tử != 0), rút gọn hết (x - r1) nên x = r1 KHÔNG là TCĐ!
            # Tại x = r2: |r2| != r1 nên tử != 0 => x = r2 LÀ 1 TCĐ!
            # Tổng số đường tiệm cận đứng và tiệm cận ngang là 1 + 1 = 2!
            eff_b = max(3, band)
            stem = (
                f'[Ôn tập Vận dụng] Tổng số đường tiệm cận đứng và tiệm cận ngang của đồ thị hàm số '
                f'y = [√(x² + {c_rad}) - {root_val}] / (x² {b_mid} {c_end}) là:'
            )
            opts, c_idx, whys = _pack_options_with_misconceptions(
                '2',
                f'Chính xác: Có 1 TCN (y = 0 do bậc tử < bậc mẫu) và chỉ 1 TCĐ (x = {r2}), vì nghiệm x = {r1} bị tử số triệt tiêu hoàn toàn!',
                [
                    ('3', f'Bẫy kinh điển: bạn đếm cả x = {r1} là TCĐ mà quên thay x = {r1} lên tử thấy √({r1}² + {c_rad}) - {root_val} = 0 triệt tiêu mất nghiệm đơn ở mẫu!'),
                    ('1', 'Lỗi bỏ sót tiệm cận ngang y = 0 khi x → ±∞ (bậc tử = 1 < bậc mẫu = 2).'),
                    ('4', 'Lỗi tưởng √(x²) khi x → ±∞ sinh ra 2 tiệm cận ngang khác nhau (ở đây lim đều về 0) và đếm dư cả 2 nghiệm mẫu!'),
                ],
                rng,
            )
            return VerifiedExamItem(
                archetype_id='gdpt2018_toan12_radical_asymptote_trap',
                blueprint_source='gdpt2018_3part_solver',
                subject_code='TOAN',
                grade_band=grade,
                topic_id='toan12_tiem_can_nang_cao',
                topic_title_vi='Bẫy triệt tiêu nghiệm Tiệm cận hàm chứa căn (Vận dụng)',
                difficulty_band=eff_b,
                difficulty_label_vi=DIFFICULTY_BAND_LABELS_VI[eff_b],
                prompt=stem,
                locked_tokens=(f'x² + {c_rad}', str(root_val)),
                options=opts,
                correct_index=c_idx,
                option_misconceptions_vi=whys,
                step_by_step_fix_vi=(
                    f'Bước 1: TXĐ D = ℝ. Khi x → ±∞, bậc tử (1) < bậc mẫu (2) ⇒ lim y = 0 ⇒ có đúng 1 TCN y = 0.\n'
                    f'Bước 2: Mẫu bằng 0 tại x = {r1} và x = {r2}. Thay x = {r1} vào tử được 0, nhân liên hợp khử sạch (x - {r1}) ⇒ x = {r1} KHÔNG là TCĐ; chỉ có x = {r2} là TCĐ.\n'
                    f'Bước 3: Vậy đồ thị có tổng cộng 1 + 1 = 2 đường tiệm cận.'
                ),
                key_formula_vi='Nghiệm mẫu làm tử = 0 phải nhân liên hợp rút gọn trước khi kết luận TCĐ!',
                content_hash=_hash_stem(stem),
                is_review_topic=True,
            )

        # CHỦ ĐỀ HIỆN TẠI THÁNG 12 LỚP 12: Quy tắc hình hộp ABCD.A'B'C'D' & Xác suất Bayes / Tích phân vận tốc đổi dấu
        if band <= 2:
            # Quy tắc hình hộp trong không gian Oxyz (Chương II Toán 12 — học ngay trong Tháng 11-12!)
            ax, ay, az = rng.randint(1, 3), rng.randint(0, 3), rng.randint(1, 3)
            bx, by, bz = ax + rng.randint(2, 4), ay + rng.randint(-2, 2), az + rng.randint(0, 2)
            dx, dy, dz = ax + rng.randint(-2, 1), ay + rng.randint(2, 4), az + rng.randint(1, 3)
            a1x, a1y, a1z = ax + rng.randint(0, 2), ay + rng.randint(-1, 2), az + rng.randint(3, 6)
            # AC' = AB + AD + AA' => C' = B + D + A' - 2A
            c1x = bx + dx + a1x - 2 * ax
            c1y = by + dy + a1y - 2 * ay
            c1z = bz + dz + a1z - 2 * az
            sum_c1 = c1x + c1y + c1z
            wrong_minus_1a = (bx + dx + a1x - ax) + (by + dy + a1y - ay) + (bz + dz + a1z - az)
            wrong_plus_2a = (bx + dx + a1x + 2 * ax) + (by + dy + a1y + 2 * ay) + (bz + dz + a1z + 2 * az)
            stem = (
                f'Trong không gian Oxyz, cho hình hộp ABCD.A\'B\'C\'D\' biết A({ax}; {ay}; {az}), '
                f'B({bx}; {by}; {bz}), D({dx}; {dy}; {dz}) và A\'({a1x}; {a1y}; {a1z}). '
                f'Gọi C\'(x; y; z) là đỉnh đối diện với A qua tâm hình hộp. Giá trị của x + y + z bằng:'
            )
            opts, c_idx, whys = _pack_options_with_misconceptions(
                str(sum_c1),
                f'Chính xác: Theo quy tắc hình hộp AC\' = AB + AD + AA\' ⇒ C\' = B + D + A\' - 2A = ({c1x}; {c1y}; {c1z}) ⇒ x + y + z = {sum_c1}.',
                [
                    (str(wrong_minus_1a), 'Lỗi biến đổi tọa độ: bạn chỉ trừ 1 lần tọa độ A (B + D + A\' - A, đây là công thức hình bình hành chứ không phải 3 vectơ chung gốc A của hình hộp C\' = B + D + A\' - 2A)!'),
                    (str(wrong_plus_2a), 'Lỗi chuyển vế nhầm dấu: C\' - A = (B - A) + (D - A) + (A\' - A) ⇒ C\' = B + D + A\' - 2A.'),
                    (f'{c1x + c1y - c1z}', 'Lỗi cộng nhầm dấu cao độ z khi thu gọn 4 điểm.'),
                ],
                rng,
            )
            return VerifiedExamItem(
                archetype_id=f'gdpt2018_toan12_parallelepiped_oxyz_b{band}',
                blueprint_source='gdpt2018_3part_solver',
                subject_code='TOAN',
                grade_band=grade,
                topic_id='toan12_vecto_khong_gian_oxyz',
                topic_title_vi='Quy tắc Hình hộp & Tọa độ không gian Oxyz (Tháng 12)',
                difficulty_band=band,
                difficulty_label_vi=band_label,
                prompt=stem,
                locked_tokens=(f'A({ax}; {ay}; {az})', f'B({bx}; {by}; {bz})', f'D({dx}; {dy}; {dz})'),
                options=opts,
                correct_index=c_idx,
                option_misconceptions_vi=whys,
                step_by_step_fix_vi=(
                    f'Bước 1: Áp dụng quy tắc hình hộp xuất phát từ đỉnh A: AC\' = AB + AD + AA\'.\n'
                    f'Bước 2: Suy ra C\' = B + D + A\' - 2A = ({c1x}; {c1y}; {c1z}).\n'
                    f'Bước 3: Tổng x + y + z = {c1x} + ({c1y}) + ({c1z}) = {sum_c1}.'
                ),
                key_formula_vi='Quy tắc hình hộp: AC\' = AB + AD + AA\' ⇔ C\' = B + D + A\' - 2A.',
                content_hash=_hash_stem(stem),
            )

        if band == 3:
            # Cân bằng lực căng 3 chân giá đỡ đèn trong không gian 3D (Bài toán thực tế SGK Toán 12 GDPT 2018 Chương II!)
            weight_p = rng.choice([18, 24, 30, 36])
            deg_axis = 60  # Mỗi chân hợp với trục thẳng đứng góc 60° -> cos 60° = 0.5 -> 3 * T * cos(60°) = P => 1.5 * T = P => T = 2P/3!
            t_each = (2 * weight_p) // 3
            stem = (
                f'Một chiếc đèn chùm có trọng lượng P = {weight_p} N được treo cân bằng nhờ ba sợi dây cáp không dãn '
                f'OA, OB, OC có độ dài bằng nhau, mỗi dây đều tạo với trục thẳng đứng một góc {deg_axis}°. '
                f'Độ lớn lực căng T trên mỗi sợi dây cáp bằng:'
            )
            opts, c_idx, whys = _pack_options_with_misconceptions(
                f'{t_each} N',
                f'Chính xác: Chiếu lên phương thẳng đứng: 3·T·cos(60°) = P ⇔ 3·T·0,5 = {weight_p} ⇒ T = {t_each} N.',
                [
                    (f'{weight_p // 3} N', f'Lỗi chia đều P/3 = {weight_p // 3} N mà quên chiếu vectơ lực căng nghiêng góc 60° lên phương thẳng đứng (quên chia cho cos 60°)!'),
                    (f'{weight_p} N', 'Lỗi quên hệ số 3 sợi dây cùng chịu tải đối xứng.'),
                    (f'{round(weight_p / (3 * (math.sqrt(3)/2)), 1)} N', 'Lỗi dùng nhầm sin(60°) thay vì cos(60°) khi chiếu lên phương thẳng đứng!'),
                ],
                rng,
            )
            return VerifiedExamItem(
                archetype_id='gdpt2018_toan12_3d_cable_tension_b3',
                blueprint_source='gdpt2018_3part_solver',
                subject_code='TOAN',
                grade_band=grade,
                topic_id='toan12_vecto_khong_gian_oxyz',
                topic_title_vi='Ứng dụng Vectơ không gian tính lực căng dây 3D (Tháng 12)',
                difficulty_band=3,
                difficulty_label_vi=band_label,
                prompt=stem,
                locked_tokens=(f'{weight_p} N', f'{deg_axis}°'),
                options=opts,
                correct_index=c_idx,
                option_misconceptions_vi=whys,
                step_by_step_fix_vi=(
                    f'Bước 1: Do 3 dây đối xứng cùng hợp với trục đứng góc 60°, tổng hình chiếu thẳng đứng của 3 lực căng là 3·T·cos(60°).\n'
                    f'Bước 2: Cân bằng lực: 3·T·0,5 = {weight_p} ⇒ T = {weight_p} / 1,5 = {t_each} N.'
                ),
                key_formula_vi='Cân bằng 3 lực đối xứng trong không gian: 3·|T|·cos(α) = |P|.',
                content_hash=_hash_stem(stem),
            )

        # Band 4 (Vận dụng cao): Xác suất toàn phần & Công thức Bayes hai giai đoạn
        p_m1 = rng.choice([60, 70])
        p_m2 = 100 - p_m1
        def_1 = rng.choice([2, 3])
        def_2 = rng.choice([4, 5])
        num_1 = p_m1 * def_1
        num_2 = p_m2 * def_2
        total_def = num_1 + num_2
        p_bayes = round(num_2 / total_def, 3)
        p_total_pct = round(total_def / 100.0, 2)
        stem = (
            f'Một nhà máy có 2 dây chuyền: Dây chuyền I sản xuất {p_m1}% sản lượng (tỉ lệ phế phẩm {def_1}%), '
            f'Dây chuyền II sản xuất {p_m2}% sản lượng (tỉ lệ phế phẩm {def_2}%). Lấy ngẫu nhiên 1 sản phẩm kiểm tra thấy bị lỗi; '
            f'xác suất sản phẩm lỗi đó do Dây chuyền II sản xuất bằng (làm tròn 3 chữ số thập phân):'
        )
        opts, c_idx, whys = _pack_options_with_misconceptions(
            f'{p_bayes:.3f}',
            f'Chính xác (Bayes): P(II|Lỗi) = ({p_m2}%·{def_2}%) / ({p_m1}%·{def_1}% + {p_m2}%·{def_2}%) = {num_2}/{total_def} ≈ {p_bayes:.3f}.',
            [
                (f'{p_total_pct / 100:.4f}', 'Lỗi dừng giữa chừng: đây mới là xác suất toàn phần P(Lỗi), chưa chia ngược theo công thức Bayes!'),
                (f'{round(num_1 / total_def, 3):.3f}', 'Lỗi đọc nhầm biến cố: bạn vừa tính P(I|Lỗi) của dây chuyền I thay vì dây chuyền II!'),
                (f'{round(def_2 / (def_1 + def_2), 3):.3f}', 'Lỗi bỏ quên trọng số tỉ lệ sản lượng của từng dây chuyền!'),
            ],
            rng,
        )
        return VerifiedExamItem(
            archetype_id='gdpt2018_toan12_bayes_b4',
            blueprint_source='gdpt2018_3part_solver',
            subject_code='TOAN',
            grade_band=grade,
            topic_id='toan12_xac_suat_bayes',
            topic_title_vi='Xác suất có điều kiện & Công thức Bayes (Vận dụng cao)',
            difficulty_band=4,
            difficulty_label_vi=band_label,
            prompt=stem,
            locked_tokens=(f'{p_m1}%', f'{def_1}%', f'{p_m2}%', f'{def_2}%'),
            options=opts,
            correct_index=c_idx,
            option_misconceptions_vi=whys,
            step_by_step_fix_vi=(
                f'Bước 1: Xác suất toàn phần P(Lỗi) = {p_m1/100:.2f}×{def_1/100:.2f} + {p_m2/100:.2f}×{def_2/100:.2f} = {total_def/10000:.4f}.\n'
                f'Bước 2: Áp dụng Bayes: P(II|Lỗi) = {num_2}/{total_def} ≈ {p_bayes:.3f}.'
            ),
            key_formula_vi='Công thức Bayes: P(B₂|A) = P(B₂)·P(A|B₂) / [P(B₁)·P(A|B₁) + P(B₂)·P(A|B₂)].',
            content_hash=_hash_stem(stem),
        )

    # ==================== MÔN VẬT LÍ PHẦN I (THÁNG 12: KHÍ LÝ TƯỞNG & TỪ TRƯỜNG) ====================
    if subj in {'VAT_LY', 'VAT_LI'}:
        n_turns = rng.choice([100, 200])
        area_cm2 = rng.choice([20, 40, 50])
        b_tesla = rng.choice([0.2, 0.4, 0.5])
        angle_plane = 30  # hợp với MẶT PHẲNG khung 30° => hợp pháp tuyến α = 60°!
        dt_sec = 0.2
        phi_1 = n_turns * b_tesla * (area_cm2 * 1e-4) * 0.5
        emf = round(phi_1 / dt_sec, 2)
        wrong_no_cm2 = round(emf * 1e4, 0)
        wrong_angle = round((n_turns * b_tesla * (area_cm2 * 1e-4) * (math.sqrt(3) / 2)) / dt_sec, 2)
        stem = (
            f'Khung dây phẳng {n_turns} vòng, diện tích mỗi vòng {area_cm2} cm² đặt trong từ trường đều B = {b_tesla} T '
            f'sao cho vectơ B hợp với MẶT PHẲNG khung dây góc {angle_plane}°. Cho B giảm đều về 0 trong {dt_sec} s, '
            f'độ lớn suất điện động cảm ứng xuất hiện trong khung bằng:'
        )
        opts, c_idx, whys = _pack_options_with_misconceptions(
            f'{emf} V',
            f'Chính xác: α = 90° - 30° = 60°, S = {area_cm2}·10⁻⁴ m² ⇒ |e_c| = N·B·S·cos(60°)/Δt = {emf} V.',
            [
                (f'{wrong_angle} V', 'Bẫy góc kinh điển: 30° là góc hợp với MẶT PHẲNG khung, còn góc α trong công thức Φ = NBS·cos(α) phải hợp với VECTƠ PHÁP TUYẾN (α = 60°)!'),
                (f'{int(wrong_no_cm2)} V', 'Lỗi quên đổi diện tích cm² sang m² (phải nhân 10⁻⁴)!'),
                (f'{round(phi_1, 3)} V', 'Lỗi mới tính độ biến thiên từ thông |ΔΦ| mà quên chia cho khoảng thời gian Δt!'),
            ],
            rng,
        )
        return VerifiedExamItem(
            archetype_id=f'gdpt2018_ly12_faraday_b{band}',
            blueprint_source='gdpt2018_3part_solver',
            subject_code='VAT_LY',
            grade_band=grade,
            topic_id='ly12_cam_ung_dien_tu',
            topic_title_vi='Suất điện động cảm ứng Faraday & Bẫy góc pháp tuyến (Tháng 12)',
            difficulty_band=max(2, band),
            difficulty_label_vi=DIFFICULTY_BAND_LABELS_VI[max(2, band)],
            prompt=stem,
            locked_tokens=(f'{n_turns} vòng', f'{area_cm2} cm²', f'{b_tesla} T'),
            options=opts,
            correct_index=c_idx,
            option_misconceptions_vi=whys,
            step_by_step_fix_vi=(
                f'Bước 1: Đổi S = {area_cm2}·10⁻⁴ m² và tính góc pháp tuyến α = 90° - 30° = 60°.\n'
                f'Bước 2: |e_c| = |ΔΦ|/Δt = {n_turns}·{b_tesla}·{area_cm2}·10⁻⁴·0,5 / {dt_sec} = {emf} V.'
            ),
            key_formula_vi='Φ = N·B·S·cos(α) với α = (n, B); |e_c| = |ΔΦ| / Δt.',
            content_hash=_hash_stem(stem),
        )

    # ==================== MÔN HÓA HỌC PHẦN I (THÁNG 12: CARBOHYDRATE HIỆU SUẤT / ESTE PHENOL) ====================
    if subj == 'HOA_HOC':
        m_starch = rng.choice([162, 324])
        eff_pct = rng.choice([75, 80])
        # (C6H10O5)n -> n C6H12O6 -> 2n C2H5OH (M=46)
        n_units = m_starch / 162.0
        m_eth = round(n_units * 2 * 46 * (eff_pct / 100.0), 2)
        wrong_no_2 = round(n_units * 46 * (eff_pct / 100.0), 2)
        wrong_div_eff = round((n_units * 2 * 46) / (eff_pct / 100.0), 2)
        stem = (
            f'Lên men {m_starch} gam tinh bột thành ancol etylic (C₂H₅OH) với hiệu suất toàn bộ quá trình đạt {eff_pct}%. '
            f'Khối lượng ancol etylic thu được bằng (cho M mắt xích tinh bột = 162, C₂H₅OH = 46):'
        )
        opts, c_idx, whys = _pack_options_with_misconceptions(
            f'{m_eth} gam',
            f'Chính xác: n_(C₆H₁₀O₅) = {n_units:g} mol → n_C₂H₅OH lý thuyết = 2·{n_units:g} mol; nhân hiệu suất {eff_pct}% được {m_eth} gam.',
            [
                (f'{wrong_no_2} gam', 'Lỗi quên hệ số tỉ lệ 1 glucozơ lên men sinh ra 2 phân tử C₂H₅OH (+ 2CO₂)!'),
                (f'{wrong_div_eff} gam', 'Lỗi ngược công thức hiệu suất: tính sản phẩm thu được phải NHÂN H% chứ không phải chia H%!'),
                (f'{round(n_units * 2 * 46, 2)} gam', f'Lỗi quên nhân hiệu suất {eff_pct}% của quá trình.'),
            ],
            rng,
        )
        return VerifiedExamItem(
            archetype_id=f'gdpt2018_hoa12_starch_ferment_b{band}',
            blueprint_source='gdpt2018_3part_solver',
            subject_code='HOA_HOC',
            grade_band=grade,
            topic_id='hoa12_carbohydrate',
            topic_title_vi='Thủy phân - Lên men Carbohydrate có hiệu suất (Tháng 12)',
            difficulty_band=max(2, band),
            difficulty_label_vi=DIFFICULTY_BAND_LABELS_VI[max(2, band)],
            prompt=stem,
            locked_tokens=(f'{m_starch} gam', f'{eff_pct}%'),
            options=opts,
            correct_index=c_idx,
            option_misconceptions_vi=whys,
            step_by_step_fix_vi=(
                f'Bước 1: Sơ đồ (C₆H₁₀O₅)ₙ → n C₆H₁₂O₆ → 2n C₂H₅OH ⇒ n_mắt_xích = {m_starch}/162 = {n_units:g} mol.\n'
                f'Bước 2: m_C₂H₅OH = ({n_units:g} × 2 × 46) × {eff_pct}% = {m_eth} gam.'
            ),
            key_formula_vi='(C₆H₁₀O₅) → 2 C₂H₅OH + 2 CO₂; tính chất sản phẩm luôn NHÂN hiệu suất H%.',
            content_hash=_hash_stem(stem),
        )

    # ==================== TIẾNG ANH / SINH HỌC PHẦN I ====================
    if subj == 'TIENG_ANH':
        stem = (
            f'____ all the spatial vector exercises thoroughly in December, Linh confidently solved the 3-part mock test in Week {rng.randint(12, 18)}.'
        )
        opts, c_idx, whys = _pack_options_with_misconceptions(
            'Having reviewed',
            'Chính xác: Hành động "ôn kỹ toàn bộ bài tập vectơ" xảy ra TRƯỚC hành động quá khứ "solved" và cùng chủ ngữ "Linh" ⇒ rút gọn bằng Phân từ hoàn thành (Having + V3/ed).',
            [
                ('Having been reviewed', 'Lỗi nhầm bị động: chủ ngữ vế chính là "Linh" (người chủ động ôn bài), không phải bài tập bị ôn!'),
                ('Reviewed', 'Lỗi rút gọn bị động V3/ed sai chủ thể chủ động "Linh".'),
                ('To be reviewing', 'Lỗi dùng nguyên mẫu tiếp diễn không diễn tả hành động hoàn tất trước quá khứ.'),
            ],
            rng,
        )
        return VerifiedExamItem(
            archetype_id=f'gdpt2018_anh12_perfect_participle_b{band}',
            blueprint_source='gdpt2018_3part_solver',
            subject_code='TIENG_ANH',
            grade_band=grade,
            topic_id='anh12_perfect_participle',
            topic_title_vi='Rút gọn mệnh đề cùng chủ ngữ bằng Phân từ hoàn thành (Having V3)',
            difficulty_band=max(2, band),
            difficulty_label_vi=DIFFICULTY_BAND_LABELS_VI[max(2, band)],
            prompt=stem,
            locked_tokens=('____', 'Linh'),
            options=opts,
            correct_index=c_idx,
            option_misconceptions_vi=whys,
            step_by_step_fix_vi='Bước 1: Kiểm tra chủ ngữ mệnh đề chính ("Linh" — chủ động).\nBước 2: Hành động xảy ra trước hành động quá khứ khác ⇒ dùng Having + V3/ed.',
            key_formula_vi='Chủ động & hoàn tất trước hành động khác: Having + V3/ed, S + V2/ed.',
            content_hash=_hash_stem(stem),
        )

    # Sinh học: Phiên mã chiều ngược 5'->3' mạch bổ sung (bẫy đổi chiều trước khi phiên mã!)
    bases = [rng.choice(['A', 'T', 'G', 'X']) for _ in range(5)]
    coding_5_3 = ' '.join(bases)  # Mạch BỔ SUNG 5'->3' => mARN 5'->3' giống hệt mạch bổ sung, chỉ thay T bằng U!
    mrna_ok = ' '.join(('U' if b == 'T' else b) for b in bases)
    comp_map = {'A': 'U', 'T': 'A', 'G': 'X', 'X': 'G'}
    wrong_template_trap = ' '.join(comp_map[b] for b in bases)
    stem = (
        f"Một đoạn mạch BỔ SUNG (mạch mã hóa, không phải mạch gốc) của gen có trình tự 5' - {coding_5_3} - 3'. "
        f"Phân tử mARN được phiên mã từ gen này có trình tự là:"
    )
    opts, c_idx, whys = _pack_options_with_misconceptions(
        f"5' - {mrna_ok} - 3'",
        "Chính xác: Đề cho mạch BỔ SUNG 5'→3' (đối song song với mạch gốc 3'→5'), nên mARN 5'→3' có trình tự y hệt mạch bổ sung và chỉ thay T bằng U!",
        [
            (f"5' - {wrong_template_trap} - 3'", 'Bẫy đọc lướt đề: đề cho mạch BỔ SUNG 5\'→3\' chứ KHÔNG PHẢI mạch gốc 3\'→5\', nên nếu bạn lấy bổ sung A→U, T→A ngay sẽ bị ngược hoàn toàn!'),
            (f"5' - {coding_5_3} - 3'", 'Lỗi quên thay Timin (T) thành Uraxin (U) trong phân tử mARN.'),
            (f"3' - {mrna_ok} - 5'", 'Lỗi ghi ngược đầu 3\' và 5\' của phân tử mARN.'),
        ],
        rng,
    )
    return VerifiedExamItem(
        archetype_id=f'gdpt2018_sinh12_coding_strand_trap_b{band}',
        blueprint_source='gdpt2018_3part_solver',
        subject_code='SINH_HOC',
        grade_band=grade,
        topic_id='sinh12_phien_ma_nang_cao',
        topic_title_vi='Bẫy mạch bổ sung vs mạch gốc khi phiên mã mARN (Tháng 12)',
        difficulty_band=max(2, band),
        difficulty_label_vi=DIFFICULTY_BAND_LABELS_VI[max(2, band)],
        prompt=stem,
        locked_tokens=(coding_5_3, 'BỔ SUNG'),
        options=opts,
        correct_index=c_idx,
        option_misconceptions_vi=whys,
        step_by_step_fix_vi=(
            f"Bước 1: Đọc kỹ đề cho mạch BỔ SUNG 5' - {coding_5_3} - 3' ⇒ mạch gốc là 3'→5' bổ sung với nó.\n"
            f"Bước 2: mARN 5'→3' chỉ cần lấy mạch bổ sung 5'→3' thay T bằng U ⇒ 5' - {mrna_ok} - 3'."
        ),
        key_formula_vi="Mạch bổ sung ADN (5'→3') giống hệt mARN (5'→3') chỉ thay T → U.",
        content_hash=_hash_stem(stem),
    )


async def maybe_polish_stem_with_gemini(
    item: VerifiedExamItem,
    settings: Settings,
) -> str:
    if settings.gemini_mock_mode or not settings.has_gemini_key or item.exam_part == 2:
        return item.prompt
    service = GeminiService(settings)
    sys_prompt = (
        'Bạn là biên tập viên đề thi Tốt nghiệp THPT Quốc gia Việt Nam (GDPT 2018).\n'
        'Nhiệm vụ: diễn đạt lại câu hỏi dưới đây cho mạch lạc, chuẩn mực đề thi THPT (tối đa 280 ký tự), '
        'TUYỆT ĐỐI GIỮ NGUYÊN 100% MỌI CON SỐ, TỌA ĐỘ, ĐƠN VỊ, KÝ HIỆU TOÁN/HÓA/SINH VÀ YÊU CẦU HỎI để không làm đổi đáp án.\n'
        'Chỉ trả về JSON: {"polishedStem": "<câu hỏi đã trau chuốt>"}'
    )
    body = {
        'systemInstruction': {'parts': [{'text': sys_prompt}]},
        'contents': [{'role': 'user', 'parts': [{'text': item.prompt}]}],
        'generationConfig': {
            'temperature': 0.3,
            'maxOutputTokens': 320,
            'responseMimeType': 'application/json',
        },
    }
    try:
        raw, _ = await service._generate_with_fast_fallback(body)
        parsed = _parse_json_object(_extract_candidate_text(raw) or '{}')
        cand = str(parsed.get('polishedStem', '')).strip()
        if cand and len(cand) >= 24 and all(tok in cand for tok in item.locked_tokens):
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
    """Chuẩn bị Bộ Đề Chuẩn THPT GDPT 2018 theo đúng tiến độ tháng thực tế (1 câu Báo thức + Đề 3 Phần I - II - III)."""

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
    curriculum_info = get_realtime_curriculum_focus(clean_grade, target_date.month)
    profile_summary: dict[str, Any] = {}
    try:
        from app.services.firestore_bank_store import FirestoreBankStore
        from app.services.learning_profile_service import synthesize_subject_learning_profile

        profile_summary = synthesize_subject_learning_profile(
            FirestoreBankStore(db=db, settings=settings),
            db,
            user_id=user.id,
            subject_code=clean_subj,
            grade_level=clean_grade,
        )
    except Exception:
        profile_summary = {}

    date_tag = target_date.isoformat()
    deck_prefix = f'mdeck3p_{date_tag}_{clean_subj}_'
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
        return _serialize_deck_response(
            existing[:deck_size],
            date_tag,
            clean_grade,
            band,
            band_label,
            streak_days,
            curriculum_info,
            profile_summary=profile_summary,
        )

    past_prompts = list(
        db.scalars(
            select(Question.prompt).where(Question.target_user_id == user.id).limit(200)
        )
    )
    seen_hashes = {_hash_stem(p) for p in past_prompts if p}

    # Cấu trúc chuẩn Đề THPT 3 Phần rõ chữ:
    # Slot 0: Báo thức sáng chính (Phần I theo tiến độ tháng hiện tại)
    # Slot 1: PHẦN I — Trắc nghiệm 4 phương án lựa chọn (hoặc Ôn tập nâng cao band >= 3)
    # Slot 2: PHẦN II — Trắc nghiệm Đúng / Sai (4 mệnh đề a, b, c, d)
    # Slot 3: PHẦN III — Trắc nghiệm Trả lời ngắn (Tự điền đáp số)
    part_plan = [1, 1, 2, 3]
    created_rows: list[Question] = list(existing)
    attempt_cursor = 0
    while len(created_rows) < deck_size and attempt_cursor < 36:
        slot_idx = len(created_rows)
        slot_part = part_plan[slot_idx] if slot_idx < len(part_plan) else ((slot_idx % 3) + 1)
        review_old = (slot_idx == 1 and (bool(profile_summary.get('weakTopics')) or (clean_subj == 'TOAN' and clean_grade == 'Lớp 12')))
        rng = random.Random(f'{user.id}:{date_tag}:{clean_subj}:p{slot_part}:b{band}:try{attempt_cursor}')
        attempt_cursor += 1
        solved = solve_verified_archetype_item(
            subject_code=clean_subj,
            grade_band=clean_grade,
            difficulty_band=band,
            rng=rng,
            exam_part=slot_part,
            current_month=target_date.month,
            force_review_old_topic=review_old,
        )
        if solved.content_hash in seen_hashes and attempt_cursor < 28:
            continue
        seen_hashes.add(solved.content_hash)
        final_stem = await maybe_polish_stem_with_gemini(solved, settings)

        qid = f'{deck_prefix}{slot_idx:02d}_p{solved.exam_part}_{solved.content_hash[:8]}'
        letter = ['A', 'B', 'C', 'D'][solved.correct_index]
        accepted_list = list(solved.accepted_answers) if solved.accepted_answers else [
            letter,
            letter.lower(),
            solved.options[solved.correct_index],
        ]
        q_row = Question(
            id=qid[:64],
            subject_code=solved.subject_code,
            grade_band=solved.grade_band,
            topic_id=solved.topic_id,
            difficulty=solved.difficulty_band,
            prompt=final_stem,
            answer_spec_json={
                'accepted': accepted_list,
                'examPart': solved.exam_part,
                'examPartLabelVi': solved.exam_part_label_vi,
                'questionFormat': solved.question_format,
                'isReviewTopic': solved.is_review_topic,
                'options': solved.options,
                'correctOptionIndex': solved.correct_index,
                'optionMisconceptionsVi': solved.option_misconceptions_vi,
                'statements': [s.to_dict() for s in solved.statements],
                'shortAnswerCanonical': solved.short_answer_canonical,
                'shortAnswerUnitHintVi': solved.short_answer_unit_hint_vi,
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
            model_version='gdpt2018-3part-solver-v2',
            approved_by='deterministic_solver',
        )
        db.add(q_row)
        created_rows.append(q_row)

    db.commit()
    return _serialize_deck_response(
        created_rows,
        date_tag,
        clean_grade,
        band,
        band_label,
        streak_days,
        curriculum_info,
        profile_summary=profile_summary,
    )


def _serialize_deck_response(
    rows: list[Question],
    date_tag: str,
    grade_band: str,
    band: int,
    band_label: str,
    streak_days: int,
    curriculum_info: dict[str, Any],
    *,
    profile_summary: dict[str, Any] | None = None,
) -> dict[str, Any]:
    items = []
    for idx, q in enumerate(rows):
        spec = q.answer_spec_json or {}
        part = int(spec.get('examPart', 1))
        items.append(
            {
                'slot': 'alarm_primary' if idx == 0 else f'part_{part}',
                'questionId': q.id,
                'subjectCode': q.subject_code,
                'gradeBand': q.grade_band,
                'topicId': q.topic_id,
                'topicTitleVi': spec.get('topicTitleVi', q.topic_id),
                'difficultyBand': q.difficulty,
                'difficultyLabelVi': spec.get('difficultyLabelVi', band_label),
                'examPart': part,
                'examPartLabelVi': spec.get('examPartLabelVi', EXAM_PART_LABELS_VI.get(part, EXAM_PART_LABELS_VI[1])),
                'questionFormat': spec.get('questionFormat', 'mcq'),
                'isReviewTopic': bool(spec.get('isReviewTopic', False)),
                'blueprintSource': spec.get('blueprintSource', 'gdpt2018_3part_solver'),
                'prompt': q.prompt,
                'options': spec.get('options', []),
                'correctOptionIndex': spec.get('correctOptionIndex', 0),
                'optionMisconceptionsVi': spec.get('optionMisconceptionsVi', []),
                'statements': spec.get('statements', []),
                'shortAnswerCanonical': spec.get('shortAnswerCanonical', ''),
                'acceptedAnswers': spec.get('accepted', []),
                'shortAnswerUnitHintVi': spec.get('shortAnswerUnitHintVi', ''),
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
        'curriculumFocus': curriculum_info,
        'weakTopics': list((profile_summary or {}).get('weakTopics') or [])[:4],
        'recommendedTransitionFocus': str((profile_summary or {}).get('recommendedTransitionFocus') or ''),
        'deckSize': len(items),
        'items': items,
    }


_MICRO_QUIZ_TIER_1_BANK: dict[str, list[dict[str, Any]]] = {
    'TOAN': [
        {
            'prompt': 'Công thức tính thể tích khối chóp có diện tích đáy $B$ và chiều cao $h$ là gì?',
            'options': ['V = B · h', 'V = (1/3) · B · h', 'V = (1/2) · B · h', 'V = (4/3) · B · h'],
            'correctIndex': 1,
            'hintVi': 'Khối chóp luôn có hệ số 1/3 so với khối lăng trụ cùng đáy và chiều cao.',
            'topicId': 'hinh_hoc_khong_gian',
            'knowledgeKind': 'theory',
        },
        {
            'prompt': 'Đạo hàm của hàm số $y = e^{2x}$ là gì?',
            'options': ["y' = e^{2x}", "y' = 2e^{2x}", "y' = 2x·e^{2x-1}", "y' = (1/2)e^{2x}"],
            'correctIndex': 1,
            'hintVi': 'Nhớ quy tắc hàm hợp: (e^u)\' = u\' · e^u.',
            'topicId': 'dao_ham_mu_log',
            'knowledgeKind': 'theory',
        },
        {
            'prompt': 'Điều kiện đủ để hàm số $f(x)$ đạt cực đại tại điểm $x_0$ (có đạo hàm trên khoảng chứa $x_0$) là gì?',
            'options': [
                "$f'(x)$ đổi dấu từ dương (+) sang âm (−) khi qua $x_0$",
                "$f'(x)$ đổi dấu từ âm (−) sang dương (+) khi qua $x_0$",
                "$f'(x_0) = 0$ và không cần đổi dấu",
                "$f(x_0) > 0$ trên toàn tập xác định",
            ],
            'correctIndex': 0,
            'hintVi': 'Đang tăng (+) rồi giảm (−) mới tạo đỉnh cực đại; chỉ riêng f\'(x0)=0 là chưa đủ.',
            'topicId': 'khao_sat_ham_so',
            'knowledgeKind': 'concept_trap',
        },
        {
            'prompt': 'Khoảng cách từ điểm $M(x_0; y_0; z_0)$ đến mặt phẳng $(Oxy)$ trong không gian $Oxyz$ bằng biểu thức nào?',
            'options': ['$|z_0|$', '$\\sqrt{x_0^2 + y_0^2}$', '$|x_0| + |y_0|$', '$\\sqrt{x_0^2 + y_0^2 + z_0^2}$'],
            'correctIndex': 0,
            'hintVi': 'Khoảng cách tới (Oxy) là |z0|; còn √(x0² + y0²) là khoảng cách tới trục Oz (rất hay nhầm!).',
            'topicId': 'vecto_khong_gian_oxyz',
            'knowledgeKind': 'concept_trap',
        },
        {
            'prompt': 'Khẳng định nào ĐÚNG về đường tiệm cận đứng $x = x_0$ của hàm phân thức $y = \\frac{P(x)}{Q(x)}$?',
            'options': [
                'Mọi nghiệm của mẫu $Q(x)=0$ đều chắc chắn là tiệm cận đứng',
                'Nghiệm $x_0$ của mẫu chỉ là TCĐ nếu không bị triệt tiêu hết với tử (hoặc giới hạn một bên ra $\\pm\\infty$)',
                'Chỉ cần $\\lim_{x\\to+\\infty} y = x_0$ là có TCĐ',
                'Hàm phân thức không bao giờ có tiệm cận ngang',
            ],
            'correctIndex': 1,
            'hintVi': 'Bẫy hay gặp: nếu cả tử và mẫu đều bằng 0 tại x0 thì phải khử nhân tử trước khi kết luận TCĐ.',
            'topicId': 'khao_sat_ham_so',
            'knowledgeKind': 'concept_trap',
        },
    ],
    'VAT_LY': [
        {
            'prompt': 'Đơn vị đo cường độ dòng điện trong hệ SI là gì?',
            'options': ['Vôn (V)', 'Ampe (A)', 'Ôm (Ω)', 'Oát (W)'],
            'correctIndex': 1,
            'hintVi': 'Ký hiệu I đo bằng A (Ampe).',
            'topicId': 'dong_dien',
            'knowledgeKind': 'theory',
        },
        {
            'prompt': 'Trong công thức từ thông $\\Phi = N \\cdot B \\cdot S \\cdot \\cos\\alpha$, góc $\\alpha$ là góc hợp bởi hai yếu tố nào?',
            'options': [
                'Vectơ cảm ứng từ $\\vec{B}$ và vectơ pháp tuyến $\\vec{n}$ của mặt phẳng khung dây',
                'Vectơ cảm ứng từ $\\vec{B}$ và chính mặt phẳng khung dây',
                'Chiều dòng điện $I$ và đường sức từ',
                'Bán kính khung dây và trục $Ox$',
            ],
            'correctIndex': 0,
            'hintVi': 'Nếu đề cho góc β hợp với MẶT PHẲNG khung thì phải lấy α = 90° − β!',
            'topicId': 'tu_truong_cam_ung',
            'knowledgeKind': 'concept_trap',
        },
        {
            'prompt': 'Trong định luật Charles (quá trình đẳng áp của khí lí tưởng), nhiệt độ $T$ bắt buộc phải tính theo đơn vị nào?',
            'options': ['Độ Celsius (°C)', 'Kelvin (K) với $T = t + 273$', 'Độ Fahrenheit (°F)', 'Đơn vị nào cũng giống nhau'],
            'correctIndex': 1,
            'hintVi': 'Mọi tỉ lệ trong phương trình khí lí tưởng (pV/T = const) đều bắt buộc dùng nhiệt độ tuyệt đối Kelvin.',
            'topicId': 'khi_ly_tuong',
            'knowledgeKind': 'concept_trap',
        },
    ],
    'HOA_HOC': [
        {
            'prompt': 'Công thức tính số mol $n$ từ khối lượng $m$ (gam) và khối lượng mol $M$ là gì?',
            'options': ['n = m · M', 'n = m / M', 'n = M / m', 'n = m + M'],
            'correctIndex': 1,
            'hintVi': 'Số mol bằng khối lượng chia khối lượng mol.',
            'topicId': 'mol_hoa_hoc',
            'knowledgeKind': 'theory',
        },
        {
            'prompt': 'Loại este nào sau đây tác dụng với dung dịch NaOH đun nóng theo tỉ lệ mol $1 : 2$?',
            'options': [
                'Este của phenol (như $CH_3COOC_6H_5$)',
                'Mọi este no đơn chức mạch hở (như $CH_3COOC_2H_5$)',
                'Ete đối xứng',
                'Ancol đơn chức',
            ],
            'correctIndex': 0,
            'hintVi': 'Este của phenol thủy phân sinh phenol + muối, sau đó phenol phản ứng tiếp với NaOH thứ 2!',
            'topicId': 'este_lipid',
            'knowledgeKind': 'concept_trap',
        },
        {
            'prompt': 'Đặc điểm nào giúp phân biệt phản ứng trùng hợp với phản ứng trùng ngưng?',
            'options': [
                'Trùng hợp không tách phân tử nhỏ phụ ($H_2O$); trùng ngưng luôn giải phóng phân tử nhỏ',
                'Trùng hợp chỉ dùng ở nhiệt độ âm',
                'Trùng ngưng không tạo ra mạch polymer',
                'Hai phản ứng hoàn toàn giống nhau',
            ],
            'correctIndex': 0,
            'hintVi': 'Trùng hợp cộng dồn monome có liên kết bội/vòng kém bền; trùng ngưng tách H2O, NH3...',
            'topicId': 'polymer',
            'knowledgeKind': 'theory',
        },
    ],
    'TIENG_ANH': [
        {
            'prompt': 'Trong thì Hiện tại hoàn thành (Present Perfect), động từ đi với "She" là gì?',
            'options': ['have + V3/ed', 'has + V3/ed', 'is + V-ing', 'did + V0'],
            'correctIndex': 1,
            'hintVi': 'Chủ ngữ số ít ngôi thứ 3 (he/she/it) đi với has.',
            'topicId': 'present_perfect',
        },
    ],
    'NGU_VAN': [
        {
            'prompt': 'Gọi tên sự vật này bằng tên sự vật khác có nét tương đồng gọi là biện pháp tu từ nào?',
            'options': ['So sánh', 'Ẩn dụ', 'Hoán dụ', 'Nói giảm nói tránh'],
            'correctIndex': 1,
            'hintVi': 'Ẩn dụ dựa trên quan hệ tương đồng; hoán dụ dựa trên quan hệ gần gũi.',
            'topicId': 'bien_phap_tu_tu',
        },
    ],
    'SINH_HOC': [
        {
            'prompt': 'Bào quan nào được ví là "nhà máy năng lượng" (tổng hợp ATP) của tế bào nhân thực?',
            'options': ['Ti thể', 'Ribôxôm', 'Lưới nội chất', 'Bộ máy Gôngi'],
            'correctIndex': 0,
            'hintVi': 'Nơi diễn ra hô hấp tế bào tạo ATP chính là ti thể.',
            'topicId': 'te_bao_hoc',
        },
    ],
    'LICH_SU': [
        {
            'prompt': 'Chiến thắng Điện Biên Phủ diễn ra vào ngày tháng năm nào?',
            'options': ['07/05/1954', '19/08/1945', '02/09/1945', '30/04/1975'],
            'correctIndex': 0,
            'hintVi': 'Mốc kết thúc 9 năm kháng chiến chống Pháp vào tháng 5/1954.',
            'topicId': 'lich_su_viet_nam',
        },
    ],
    'DIA_LY': [
        {
            'prompt': 'Để thể hiện cơ cấu (%) của một đối tượng qua 2–3 năm, loại biểu đồ nào chuẩn nhất?',
            'options': ['Biểu đồ Tròn', 'Biểu đồ Đường', 'Biểu đồ Cột ghép', 'Biểu đồ Kết hợp'],
            'correctIndex': 0,
            'hintVi': 'Cơ cấu ít năm (<= 3 năm) luôn ưu tiên biểu đồ Tròn.',
            'topicId': 'bieu_do_dia_ly',
        },
    ],
    'GDKT_PL': [
        {
            'prompt': 'Trong nền kinh tế, quy luật nào điều tiết sản xuất thông qua sự biến động giá cả thị trường?',
            'options': ['Quy luật giá trị', 'Quy luật bảo toàn', 'Quy luật di truyền', 'Quy luật số lớn'],
            'correctIndex': 0,
            'hintVi': 'Giá cả xoay quanh giá trị hàng hóa là biểu hiện của quy luật giá trị.',
            'topicId': 'kinh_te_vi_mo',
        },
    ],
    'CONG_NGHE_CN': [
        {
            'prompt': 'Trong mạch điện 3 pha đối xứng nối hình sao (Y), mối liên hệ giữa điện áp dây $U_d$ và điện áp pha $U_p$ là gì?',
            'options': ['U_d = U_p', 'U_d = √3 · U_p', 'U_d = U_p / √3', 'U_d = 3 · U_p'],
            'correctIndex': 1,
            'hintVi': 'Mắc hình sao (Y): I_d = I_p và U_d = √3 · U_p.',
            'topicId': 'ky_thuat_dien_ba_pha',
        },
    ],
    'CONG_NGHE_NN': [
        {
            'prompt': 'Chỉ số pH của đất trồng dưới 4,5 phản ánh tình trạng nào và cần bón gì để cải tạo?',
            'options': ['Đất chua, cần bón vôi (CaCO₃/CaO)', 'Đất kiềm nặng, cần tưới nước muối', 'Đất trung tính, không cần cải tạo', 'Đất giàu đạm hữu cơ sẵn có'],
            'correctIndex': 0,
            'hintVi': 'pH thấp (< 4,5) là đất rất chua; dùng vôi nông nghiệp để trung hòa độ chua.',
            'topicId': 'dat_trong_phan_bon',
        },
    ],
}


def compute_morning_quiz_tier(xp: int, streak: int) -> tuple[int, str]:
    if xp >= 350 and streak >= 7:
        return 3, 'Mức 3 · Vững tay'
    if xp >= 100 and streak >= 3:
        return 2, 'Mức 2 · Quen nhịp'
    return 1, 'Mức 1 · Khởi động nhẹ'


def prepare_morning_micro_quiz(
    db: Session,
    *,
    user: User,
    target_date: date,
) -> dict[str, Any]:
    """Chọn đúng 1 câu công thức/quiz ngắn theo TKB hôm nay và tăng độ khó theo (EXP, Streak)."""
    today_weekday = target_date.isoweekday()
    first_slot = db.scalar(
        select(TimetableSlot)
        .where(
            TimetableSlot.user_id == user.id,
            TimetableSlot.weekday == today_weekday,
        )
        .order_by(TimetableSlot.position.asc(), TimetableSlot.id.asc())
    )
    raw_subjects = getattr(user, 'selected_subjects_json', None) or []
    fallback_subj = str(raw_subjects[0]) if raw_subjects else 'TOAN'
    subject_code = normalize_subject_code(first_slot.subject_code if first_slot else fallback_subj)

    total_xp = int(
        db.scalar(select(func.coalesce(func.sum(XpLedger.delta), 0)).where(XpLedger.user_id == user.id)) or 0
    )
    streak = compute_user_streak_days(db, user, target_date)
    tier, tier_label = compute_morning_quiz_tier(total_xp, streak)

    date_iso = target_date.isoformat()
    completed_today = bool(
        db.scalar(
            select(XpLedger.id).where(
                XpLedger.user_id == user.id,
                XpLedger.source_type == 'morning_micro_quiz',
                XpLedger.source_id == date_iso,
            )
        )
    )

    qid = f'mquiz_{date_iso}_{subject_code}_t{tier}'
    existing = db.scalar(
        select(Question).where(
            Question.id == qid,
            Question.target_user_id == user.id,
        )
    )
    if existing is None:
        clean_grade = normalize_grade_band(user.grade_band, default='Lớp 12')
        rng = random.Random(f'{user.id}:{date_iso}:{subject_code}:t{tier}')
        # Luôn xen kẽ ngẫu nhiên câu Lí thuyết / Bẫy khái niệm mỗi sáng kể cả khi đã ở bậc 2–3 (không toàn tính toán!)
        pick_theory_today = tier == 1 or (rng.random() < 0.55)
        if pick_theory_today:
            bank = _MICRO_QUIZ_TIER_1_BANK.get(subject_code) or _MICRO_QUIZ_TIER_1_BANK['TOAN']
            chosen = bank[rng.randrange(len(bank))]
            prompt = str(chosen['prompt'])
            options = list(chosen['options'])
            correct_idx = int(chosen['correctIndex'])
            hint_vi = str(chosen['hintVi'])
            topic_id = str(chosen['topicId'])
            knowledge_kind = str(chosen.get('knowledgeKind') or 'theory')
        else:
            solved = solve_verified_archetype_item(
                subject_code=subject_code,
                grade_band=clean_grade,
                difficulty_band=tier,
                rng=rng,
                exam_part=1,
                current_month=target_date.month,
            )
            prompt = solved.prompt
            options = list(solved.options)
            correct_idx = int(solved.correct_index)
            hint_vi = solved.step_by_step_fix_vi or 'Đọc kỹ dữ kiện chính và thử lại nhé.'
            topic_id = solved.topic_id
            knowledge_kind = 'calculation'

        existing = Question(
            id=qid,
            subject_code=subject_code,
            grade_band=clean_grade,
            topic_id=topic_id,
            difficulty=tier,
            prompt=prompt,
            answer_spec_json={
                'questionFormat': 'mcq',
                'options': options,
                'correctOptionIndex': correct_idx,
                'knowledgeKind': knowledge_kind,
            },
            rubric_json={'hint_vi': hint_vi},
            status='draft',
            source_type='morning_micro_quiz',
            target_user_id=user.id,
        )
        db.add(existing)
        db.commit()

    spec = existing.answer_spec_json or {}
    k_kind = str(spec.get('knowledgeKind') or ('theory' if tier == 1 else 'calculation'))
    k_label = {
        'theory': 'Lí thuyết',
        'concept_trap': 'Bẫy dễ nhầm',
        'calculation': 'Tính toán',
    }.get(k_kind, 'Lí thuyết')
    return {
        'questionId': existing.id,
        'date': date_iso,
        'weekday': today_weekday,
        'fromTimetable': bool(first_slot),
        'subjectCode': existing.subject_code,
        'tier': tier,
        'tierLabelVi': tier_label,
        'knowledgeKind': k_kind,
        'knowledgeKindLabelVi': k_label,
        'xp': total_xp,
        'streak': streak,
        'completedToday': completed_today,
        'prompt': existing.prompt,
        'options': spec.get('options') or [],
        'hintVi': str((existing.rubric_json or {}).get('hint_vi') or ''),
    }


def submit_morning_micro_quiz(
    db: Session,
    *,
    user: User,
    target_date: date,
    question_id: str,
    selected_index: int,
) -> dict[str, Any]:
    q = db.scalar(
        select(Question).where(
            Question.id == question_id,
            Question.target_user_id == user.id,
            Question.source_type == 'morning_micro_quiz',
        )
    )
    if q is None:
        return {
            'found': False,
            'correct': False,
            'xpDelta': 0,
            'completedToday': False,
            'messageVi': 'Không tìm thấy câu khởi động sáng hôm nay.',
        }

    spec = q.answer_spec_json or {}
    correct_idx = int(spec.get('correctOptionIndex', -1))
    hint_vi = str((q.rubric_json or {}).get('hint_vi') or 'Xem lại công thức cơ bản và chọn lại nhé.')
    if int(selected_index) != correct_idx:
        return {
            'found': True,
            'correct': False,
            'xpDelta': 0,
            'completedToday': False,
            'hintVi': hint_vi,
            'messageVi': 'Chưa khớp rồi — xem gợi ý rồi chọn lại nhé!',
        }

    date_iso = target_date.isoformat()
    already = db.scalar(
        select(XpLedger.id).where(
            XpLedger.user_id == user.id,
            XpLedger.source_type == 'morning_micro_quiz',
            XpLedger.source_id == date_iso,
        )
    )
    xp_delta = 0
    if already is None:
        xp_delta = 5
        db.add(
            XpLedger(
                user_id=user.id,
                source_type='morning_micro_quiz',
                source_id=date_iso,
                reason='morning_micro_quiz_done',
                delta=xp_delta,
            )
        )
        db.commit()

    return {
        'found': True,
        'correct': True,
        'xpDelta': xp_delta,
        'completedToday': True,
        'hintVi': hint_vi,
        'messageVi': 'Chuẩn luôn! Đã chốt câu sáng +5 XP.' if xp_delta > 0 else 'Chuẩn luôn! Câu sáng hôm nay đã hoàn thành.',
    }
