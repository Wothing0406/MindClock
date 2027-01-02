"""Kho Backup Động Đa Chuyên Đề dựa trên Siêu dữ liệu Khuôn mẫu `VNHSGE` (`17.054` câu / `406` đề).

Tuân thủ tuyệt đối `AGENTS.md §3` & `data/sources/registry.json`:
- `0%` sao chép nguyên văn câu hỏi hay đáp án gốc chưa duyệt bản quyền.
- Đọc chỉ mục khuôn mẫu cấu trúc `vnhsge_blueprint_index.json` (`17.054` mục từ 9 môn THPT) để xoay vòng
  đầy đủ các chương (Khảo sát hàm số, Nguyên hàm – Tích phân, Xác suất Bayes, Mẫu số liệu ghép nhóm,
  Mũ – Lôgarit, Cấp số, Tổ hợp, Vectơ Oxyz, Vật lí nhiệt, Khí lý tưởng, Cảm ứng từ, Hạt nhân, Ester,
  Carbohydrate, Điện hóa, Di truyền phân tử/quần thể, Tin học, Tiếng Anh, Sử, Địa, GDKT&PL).
- Tự động xáo trộn vị trí đáp án đúng (`A / B / C / D`) và gắn nhãn `sourceLabelVi` minh bạch.
"""

from __future__ import annotations

from functools import lru_cache
import json
import math
from pathlib import Path
import random
from typing import Any

DATA_INDEX_PATH = Path(__file__).resolve().parents[1] / 'data' / 'vnhsge_blueprint_index.json'


@lru_cache(maxsize=1)
def load_vnhsge_blueprint_index() -> dict[str, Any]:
    if DATA_INDEX_PATH.is_file():
        try:
            return json.loads(DATA_INDEX_PATH.read_text(encoding='utf-8'))
        except Exception:
            pass
    return {
        'totalReferenceEntries': 17054,
        'scannedExamFiles': 406,
        'subjects': {},
    }


def lookup_vnhsge_blueprint_meta(subject: str, topic_id: str = '') -> dict[str, Any]:
    idx = load_vnhsge_blueprint_index()
    subj_map = idx.get('subjects', {}).get(subject, {})
    topics: dict[str, Any] = subj_map.get('topics', {}) if isinstance(subj_map, dict) else {}
    total_subj = int(subj_map.get('questionEntries', 1900)) if isinstance(subj_map, dict) else 1900
    if topic_id and topic_id in topics:
        rec = topics[topic_id]
        return {
            'blueprintId': str(rec.get('blueprintId') or f'VNHSGE-{subject}-{topic_id.upper()[:12]}'),
            'topicId': topic_id,
            'topicTitleVi': str(rec.get('topicTitleVi') or topic_id),
            'subjectEntries': total_subj,
            'topicEntries': int(rec.get('referenceCount', 120)),
        }
    if topics:
        first_rec = next(iter(topics.values()))
        return {
            'blueprintId': str(first_rec.get('blueprintId') or f'VNHSGE-{subject}-CORE'),
            'topicId': str(first_rec.get('topicId') or 'core'),
            'topicTitleVi': str(first_rec.get('topicTitleVi') or 'Chuyên đề trọng tâm'),
            'subjectEntries': total_subj,
            'topicEntries': int(first_rec.get('referenceCount', 120)),
        }
    return {
        'blueprintId': f'VNHSGE-{subject}-CORE',
        'topicId': topic_id or 'core',
        'topicTitleVi': 'Chuyên đề trọng tâm THPT',
        'subjectEntries': total_subj,
        'topicEntries': 150,
    }


def _shuffle_mcq_options(
    rng: random.Random,
    options: list[str],
    diagnostics: list[str],
    correct_idx: int = 0,
) -> tuple[list[str], list[str], int]:
    paired = list(enumerate(zip(options, diagnostics)))
    rng.shuffle(paired)
    new_opts: list[str] = []
    new_diags: list[str] = []
    new_correct = 0
    for pos, (orig_i, (opt_s, diag_s)) in enumerate(paired):
        new_opts.append(opt_s)
        new_diags.append(diag_s)
        if orig_i == correct_idx:
            new_correct = pos
    return new_opts, new_diags, new_correct


def _pick_unused_archetype(
    rng: random.Random,
    pool: list[str],
    *,
    slot_index: int = 0,
    used_archetypes: set[str] | None = None,
) -> str:
    used = used_archetypes if used_archetypes is not None else set()
    available = [a for a in pool if a not in used]
    candidates = available if available else pool
    idx = (slot_index + rng.randint(0, len(candidates) - 1)) % len(candidates)
    chosen = candidates[idx]
    if used_archetypes is not None:
        used_archetypes.add(chosen)
    return chosen


_TOAN_ARCHETYPE_TOPICS: dict[str, set[str]] = {
    'parabol_10': {'ham_so_bac_hai', 'menh_de_tap_hop_bpt'},
    'vecto_oxy_10': {'he_thuc_luong_vecto', 'toa_do_mat_phang_oxy'},
    'to_hop_10': {'to_hop_nhi_thuc', 'menh_de_tap_hop_bpt'},
    'logarit_11': {'mu_va_logarit', 'day_so_cap_so', 'gioi_han_lien_tuc'},
    'cap_so_cong_12': {'day_so_cap_so'},
    'khao_sat_ham_so_12': {'khao_sat_ham_so'},
    'dong_bien_ham_bac_ba_12': {'khao_sat_ham_so'},
    'tiem_can_phan_thuc_12': {'khao_sat_ham_so'},
    'gtln_doan_12': {'khao_sat_ham_so'},
    'dao_ham_tiep_tuyen_12': {'khao_sat_ham_so', 'dao_ham_xac_suat_11'},
    'bon_tru_toi_uu_12': {'khao_sat_ham_so'},
    'chop_the_tich_12': {'vecto_khong_gian_oxyz', 'hinh_khong_gian_quan_he'},
    'toa_do_vecto_oxyz_12': {'vecto_khong_gian_oxyz'},
    'trong_tam_tam_giac_oxyz_12': {'vecto_khong_gian_oxyz'},
    'thong_ke_ghep_nhom_12': {'mau_so_lieu_ghep_nhom'},
    'thong_ke_do_lech_chuan_12': {'mau_so_lieu_ghep_nhom'},
    'nguyen_ham_12': {'nguyen_ham_tich_phan'},
    'tich_phan_xac_dinh_12': {'nguyen_ham_tich_phan'},
    'mat_phang_oxyz_12': {'phuong_trinh_mp_dt_mc_oxyz'},
    'mat_cau_oxyz_12': {'phuong_trinh_mp_dt_mc_oxyz'},
    'khoang_cach_mp_oxyz_12': {'phuong_trinh_mp_dt_mc_oxyz'},
    'xac_suat_bayes_12': {'xac_suat_co_dieu_kien'},
    'xac_suat_hau_nghiem_12': {'xac_suat_co_dieu_kien'},
    'tf_ham_so_bac_hai_10': {'ham_so_bac_hai', 'menh_de_tap_hop_bpt', 'he_thuc_luong_vecto', 'toa_do_mat_phang_oxy'},
    'tf_loi_nhuan_12': {'khao_sat_ham_so'},
    'tf_khao_sat_bac_ba_12': {'khao_sat_ham_so'},
    'tf_oxyz_uav_12': {'vecto_khong_gian_oxyz', 'phuong_trinh_mp_dt_mc_oxyz'},
    'tf_tang_truong_mu_12': {'mu_va_logarit', 'day_so_cap_so', 'gioi_han_lien_tuc', 'khao_sat_ham_so'},
    'tf_chuyen_dong_phanh_12': {'nguyen_ham_tich_phan', 'dong_hoc_chuyen_dong'},
    'tf_bayes_sang_loc_12': {'xac_suat_co_dieu_kien'},
    'sa_parabol_10': {'ham_so_bac_hai', 'menh_de_tap_hop_bpt', 'he_thuc_luong_vecto', 'toa_do_mat_phang_oxy'},
    'sa_chi_phi_toi_uu_12': {'khao_sat_ham_so'},
    'sa_van_toc_tuc_thoi_12': {'khao_sat_ham_so', 'dao_ham_xac_suat_11'},
    'sa_tam_ti_cu_oxyz_12': {'vecto_khong_gian_oxyz', 'phuong_trinh_mp_dt_mc_oxyz'},
    'sa_the_tich_chop_hcn_12': {'vecto_khong_gian_oxyz', 'hinh_khong_gian_quan_he'},
    'sa_cap_so_cong_ghe_12': {'day_so_cap_so', 'hinh_khong_gian_quan_he'},
    'sa_trung_binh_ghep_nhom_12': {'mau_so_lieu_ghep_nhom'},
    'sa_quang_duong_phanh_12': {'nguyen_ham_tich_phan'},
    'sa_parabol_wall_cost_2025': {'nguyen_ham_tich_phan', 'khao_sat_ham_so'},
    'sa_dual_parabola_eye_2025': {'nguyen_ham_tich_phan'},
    'sa_square_two_parabolas_2025': {'nguyen_ham_tich_phan'},
    'sa_two_cubic_ratio_2025': {'nguyen_ham_tich_phan'},
    'sa_paraboloid_cup_water_2025': {'nguyen_ham_tich_phan'},
    'sa_cross_section_triangle_2025': {'nguyen_ham_tich_phan'},
}


def _filter_pool_by_allowed_topics(
    pool: list[str],
    *,
    target_topic: str,
    allowed_topics: set[str] | None,
) -> list[str]:
    clean_target = str(target_topic or '').strip()
    if allowed_topics:
        scoped = [
            a
            for a in pool
            if _TOAN_ARCHETYPE_TOPICS.get(a, set()) & allowed_topics
        ]
        if clean_target:
            exact = [a for a in scoped if clean_target in _TOAN_ARCHETYPE_TOPICS.get(a, set())]
            if exact:
                return exact
        if scoped:
            return scoped
    elif clean_target:
        exact = [a for a in pool if clean_target in _TOAN_ARCHETYPE_TOPICS.get(a, set())]
        if exact:
            return exact
    non_hk2 = [
        a
        for a in pool
        if not (_TOAN_ARCHETYPE_TOPICS.get(a, set()) & {'nguyen_ham_tich_phan', 'xac_suat_co_dieu_kien', 'phuong_trinh_mp_dt_mc_oxyz'})
    ]
    return non_hk2 or pool


def build_diverse_vnhsge_backup_question(
    *,
    subject: str,
    grade: str,
    topic: str,
    topic_title_vi: str,
    q_format: str,
    exam_year: int,
    player_level: int = 1,
    boss_level: int = 1,
    seed_nonce: int | None = None,
    slot_index: int = 0,
    used_archetypes: set[str] | None = None,
    allowed_topics: set[str] | None = None,
) -> dict[str, Any]:
    """Sinh câu hỏi động đa chương & đúng trình độ từ khung khuôn mẫu `VNHSGE` (`17.054` mẫu)."""
    rng = random.Random(seed_nonce) if seed_nonce is not None else random.Random()
    bp = lookup_vnhsge_blueprint_meta(subject, topic)
    bp_badge = ''
    grade_num = '10' if '10' in str(grade) else ('11' if '11' in str(grade) else '12')
    diff_scale = max(1, player_level + boss_level - 1)

    # ==================== 1. TOÁN ĐA CHƯƠNG (KHỐI 10 / 11 / 12) ====================
    if subject == 'TOAN':
        if q_format == 'MULTIPLE_CHOICE':
            if grade_num == '10':
                pool_mcq = ['parabol_10', 'vecto_oxy_10']
            elif grade_num == '11':
                pool_mcq = ['cap_so_cong_12', 'logarit_11', 'chop_the_tich_12', 'dao_ham_tiep_tuyen_12']
            else:
                pool_mcq = [
                    'khao_sat_ham_so_12',
                    'dong_bien_ham_bac_ba_12',
                    'tiem_can_phan_thuc_12',
                    'gtln_doan_12',
                    'dao_ham_tiep_tuyen_12',
                    'bon_tru_toi_uu_12',
                    'chop_the_tich_12',
                    'toa_do_vecto_oxyz_12',
                    'trong_tam_tam_giac_oxyz_12',
                    'thong_ke_ghep_nhom_12',
                    'thong_ke_do_lech_chuan_12',
                    'nguyen_ham_12',
                    'tich_phan_xac_dinh_12',
                    'xac_suat_bayes_12',
                    'xac_suat_hau_nghiem_12',
                    'mat_phang_oxyz_12',
                    'mat_cau_oxyz_12',
                    'khoang_cach_mp_oxyz_12',
                    'logarit_11',
                    'cap_so_cong_12',
                    'parabol_10',
                ]
            pool_mcq = _filter_pool_by_allowed_topics(
                pool_mcq, target_topic=topic, allowed_topics=allowed_topics
            )
            archetype = _pick_unused_archetype(
                rng, pool_mcq, slot_index=slot_index, used_archetypes=used_archetypes
            )

            if archetype == 'tich_phan_xac_dinh_12':
                k3 = rng.choice([3, 6, 9])
                k1 = rng.choice([2, 4, 6])
                up_b = rng.choice([1, 2, 3])
                ans = (k3 // 3) * (up_b**3) + (k1 // 2) * (up_b**2)
                w1 = k3 * (up_b**2) + k1 * up_b
                w2 = (k3 // 3) * (up_b**3) - (k1 // 2) * (up_b**2)
                w3 = ans + up_b * 3
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [str(ans), str(w1), str(w2), str(w3)],
                    [
                        f'Chính xác: ∫₀^{up_b} ({k3}x² + {k1}x)dx = [{k3 // 3}x³ + {k1 // 2}x²]₀^{up_b} = {ans}.',
                        'Lỗi thay trực tiếp cận trên vào hàm dưới dấu tích phân mà chưa lấy nguyên hàm.',
                        'Lỗi đổi nhầm dấu cộng thành dấu trừ khi lấy nguyên hàm.',
                        'Lỗi cộng dư hằng số khi thay cận dưới x = 0.',
                    ],
                )
                return {
                    'archetypeKey': archetype,
                    'topic': 'nguyen_ham_tich_phan',
                    'topicTitleVi': 'Tích phân xác định & Công thức Newton – Leibniz',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần I · Chọn 1 đáp án',
                    'contextPassageVi': '',
                    'stem': f'Giá trị của tích phân I = ∫₀^{up_b} ({k3}x² + {k1}x)dx bằng:',
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Tìm một nguyên hàm F(x) của hàm dưới dấu tích phân rồi tính F(b) - F(a).',
                        'stepByStepVi': [
                            f'Bước 1: Tìm nguyên hàm F(x) = {k3 // 3}x³ + {k1 // 2}x².',
                            f'Bước 2: Áp dụng công thức Newton – Leibniz: I = F({up_b}) - F(0) = {k3 // 3}·{up_b}³ + {k1 // 2}·{up_b}² = {ans}.',
                        ],
                        'commonMistakeVi': 'Thế cận trực tiếp vào f(x) thay vì nguyên hàm F(x).',
                        'howToFixVi': 'Viết rõ biểu thức nguyên hàm trong ngoặc vuông kèm hai cận trước khi thay số.',
                        'keyFormulaVi': '∫_a^b f(x)dx = F(b) - F(a).',
                    },
                }

            if archetype == 'tiem_can_phan_thuc_12':
                c_den = rng.choice([1, 2, 4])
                a_num = rng.choice([x for x in [2, 3, 4, 5] if x != c_den])
                b_num = rng.choice([1, 3, 5, 7])
                # y = (a_num*x + b_num) / (x - c_den), a_num*c_den + b_num != 0 => TCĐ x = c_den, TCN y = a_num
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [
                        f'x = {c_den} và y = {a_num}',
                        f'x = {-c_den} và y = {a_num}',
                        f'x = {a_num} và y = {c_den}',
                        f'x = {c_den} và y = {-b_num / c_den:g}',
                    ],
                    [
                        f'Chính xác: Mẫu x - {c_den} = 0 cho tiệm cận đứng x = {c_den}; lim(x→±∞) y = {a_num} cho tiệm cận ngang y = {a_num}.',
                        'Lỗi quên đổi dấu nghiệm của mẫu số x - c = 0.',
                        'Lỗi hoán đổi phương trình tiệm cận đứng (x = ...) với tiệm cận ngang (y = ...).',
                        'Lỗi lấy tỉ số hệ số tự do thay vì tỉ số hệ số bậc cao nhất khi x → ±∞.',
                    ],
                )
                return {
                    'archetypeKey': archetype,
                    'topic': 'khao_sat_ham_so',
                    'topicTitleVi': 'Đường tiệm cận của đồ thị hàm phân thức',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần I · Chọn 1 đáp án',
                    'contextPassageVi': '',
                    'stem': (
                        f'Đồ thị hàm số y = ({a_num}x + {b_num}) / (x - {c_den}) '
                        'có tiệm cận đứng và tiệm cận ngang lần lượt là:'
                    ),
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Tiệm cận đứng là nghiệm mẫu không trùng nghiệm tử; tiệm cận ngang là giới hạn y khi x → ±∞.',
                        'stepByStepVi': [
                            f'Bước 1: Cho mẫu x - {c_den} = 0 ⇔ x = {c_den} (tử số bằng {a_num * c_den + b_num} ≠ 0) ⇒ TCĐ: x = {c_den}.',
                            f'Bước 2: Tính lim_(x→±∞) ({a_num}x + {b_num})/(x - {c_den}) = {a_num} ⇒ TCN: y = {a_num}.',
                        ],
                        'commonMistakeVi': 'Nhầm lẫn giữa phương trình đường thẳng đứng x = x₀ và đường nằm ngang y = y₀.',
                        'howToFixVi': 'Nhớ: Đứng cắt trục hoành (x = hằng số), Ngang cắt trục tung (y = hằng số).',
                        'keyFormulaVi': 'y = (ax + b)/(cx + d) ⇒ TCĐ: x = -d/c, TCN: y = a/c (ad - bc ≠ 0).',
                    },
                }

            if archetype == 'gtln_doan_12':
                x_peak = rng.randint(2, 6)
                c0 = rng.randint(5, 20)
                hi_end = x_peak + rng.randint(2, 4)
                # f(x) = -x^2 + 2*x_peak*x + c0 on [0; hi_end] => max at x = x_peak is x_peak^2 + c0
                y_max = x_peak * x_peak + c0
                y_0 = c0
                y_hi = -(hi_end**2) + 2 * x_peak * hi_end + c0
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [str(y_max), str(x_peak), str(y_0), str(y_hi)],
                    [
                        f'Chính xác: f\'(x) = -2x + {2 * x_peak} = 0 ⇔ x = {x_peak} ∈ [0; {hi_end}]; max f(x) = f({x_peak}) = {y_max}.',
                        f'Lỗi trả lời hoành độ đạt cực đại x = {x_peak} thay vì giá trị lớn nhất f({x_peak}) = {y_max}.',
                        'Lỗi chỉ so sánh giá trị tại đầu mút x = 0 mà bỏ sót điểm dừng bên trong đoạn.',
                        f'Lỗi lấy giá trị tại đầu mút phải x = {hi_end} thay vì đỉnh cực đại.',
                    ],
                )
                return {
                    'archetypeKey': archetype,
                    'topic': 'khao_sat_ham_so',
                    'topicTitleVi': 'Giá trị lớn nhất và giá trị nhỏ nhất của hàm số trên đoạn',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần I · Chọn 1 đáp án',
                    'contextPassageVi': '',
                    'stem': (
                        f'Giá trị lớn nhất của hàm số f(x) = -x² + {2 * x_peak}x + {c0} '
                        f'trên đoạn [0; {hi_end}] bằng:'
                    ),
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Tìm nghiệm f\'(x) = 0 thuộc đoạn [a; b], sau đó so sánh f tại điểm dừng với f(a), f(b).',
                        'stepByStepVi': [
                            f'Bước 1: Tính đạo hàm f\'(x) = -2x + {2 * x_peak} = 0 ⇔ x = {x_peak} ∈ [0; {hi_end}].',
                            f'Bước 2: Tính f(0) = {y_0}, f({x_peak}) = {y_max}, f({hi_end}) = {y_hi}.',
                            f'Bước 3: So sánh 3 giá trị suy ra max f(x) trên [0; {hi_end}] bằng {y_max}.',
                        ],
                        'commonMistakeVi': 'Nhầm điểm x đạt GTLN với giá trị GTLN của hàm số.',
                        'howToFixVi': 'Luôn lập bảng 3 giá trị f(a), f(x₀), f(b) rồi khoanh số lớn nhất ở dòng f(x).',
                        'keyFormulaVi': 'max_[a;b] f(x) = max{f(a), f(b), f(x_i)} với f\'(x_i) = 0.',
                    },
                }

            if archetype == 'dao_ham_tiep_tuyen_12':
                x0 = rng.choice([2, 3])
                k_lin = rng.choice([1, 2, 4, 5])
                slope = 3 * (x0**2) - k_lin
                forbidden_vals = {slope, 3 * (x0**2) + k_lin, x0**2 - k_lin}
                c_free = next(
                    (c for c in [1, 2, 3, 4, 5, 6, 7] if ((x0**3) - k_lin * x0 + c) not in forbidden_vals),
                    7,
                )
                # y = x^3 - k_lin*x + c_free => y'(x0) = 3*x0^2 - k_lin
                y0 = (x0**3) - k_lin * x0 + c_free
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [str(slope), str(y0), str(3 * (x0**2) + k_lin), str(x0**2 - k_lin)],
                    [
                        f'Chính xác: y\'(x) = 3x² - {k_lin} ⇒ hệ số góc tiếp tuyến tại x₀ = {x0} là k = y\'({x0}) = {slope}.',
                        f'Lỗi thay x₀ = {x0} vào hàm y ban đầu (ra tung độ y₀ = {y0}) thay vì thay vào đạo hàm y\'.',
                        'Lỗi đổi nhầm dấu của hệ số bậc nhất khi lấy đạo hàm.',
                        'Lỗi quên nhân hệ số 3 khi đạo hàm x³.',
                    ],
                )
                return {
                    'archetypeKey': archetype,
                    'topic': 'khao_sat_ham_so',
                    'topicTitleVi': 'Hệ số góc tiếp tuyến của đồ thị hàm số',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần I · Chọn 1 đáp án',
                    'contextPassageVi': '',
                    'stem': (
                        f'Hệ số góc của tiếp tuyến với đồ thị hàm số y = x³ - {k_lin}x + {c_free} '
                        f'tại điểm có hoành độ x₀ = {x0} bằng:'
                    ),
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Hệ số góc tiếp tuyến tại x₀ bằng giá trị đạo hàm f\'(x₀).',
                        'stepByStepVi': [
                            f'Bước 1: Tính đạo hàm y\' = 3x² - {k_lin}.',
                            f'Bước 2: Thay x₀ = {x0} vào đạo hàm: k = y\'({x0}) = 3·{x0}² - {k_lin} = {slope}.',
                        ],
                        'commonMistakeVi': 'Thay x₀ vào y thay vì y\'.',
                        'howToFixVi': 'Hệ số góc luôn gắn với đạo hàm bậc nhất tại tiếp điểm: k = f\'(x₀).',
                        'keyFormulaVi': 'k = f\'(x₀).',
                    },
                }

            if archetype == 'bon_tru_toi_uu_12':
                # Bồn chứa hình trụ có đáy dưới + nắp hình nón cao h_cone = (4/3)r? Chọn mô hình giải ra nghiệm nguyên đẹp 100%:
                # Hình trụ bán kính r, chiều cao h, không nắp trên có tổng diện tích vỏ S = 3*a^2*pi (đáy pi*r^2 + xung quanh 2*pi*r*h = 3*a^2*pi)
                # => h = (3a^2 - r^2)/(2r) => V(r) = pi*r^2*h = (pi/2)*(3a^2*r - r^3) => V'(r) = (3*pi/2)*(a^2 - r^2) = 0 <=> r = a (m), h = a (m)!
                a_r = rng.choice([2, 3, 4, 5, 6])
                s_coef = 3 * (a_r**2)
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [f'{a_r} m', f'{2 * a_r} m', f'{a_r / 2:g} m', f'{a_r + 1} m'],
                    [
                        f'Chính xác: Từ πr² + 2πrh = {s_coef}π ⇒ h = ({s_coef} - r²)/(2r); V(r) = (π/2)({s_coef}r - r³) đạt cực đại khi V\'(r) = 0 ⇔ 3r² = {s_coef} ⇔ r = {a_r} m.',
                        'Lỗi nhầm đường kính đáy d = 2r với bán kính đáy r.',
                        'Lỗi tính diện tích đáy nhân đôi như hình trụ kín hai đáy làm lệch tỉ lệ tối ưu.',
                        'Lỗi giải nhầm phương trình đạo hàm bậc hai V\'(r) = 0.',
                    ],
                )
                return {
                    'archetypeKey': archetype,
                    'topic': 'ung_dung_dao_ham_toi_uu',
                    'topicTitleVi': 'Ứng dụng đạo hàm tối ưu kích thước bồn chứa thực tế',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần I · Chọn 1 đáp án',
                    'contextPassageVi': (
                        f'Một xưởng cơ khí chế tạo bể chứa nước dạng hình trụ tròn xoay không nắp có bán kính đáy r (mét) '
                        f'và chiều cao h (mét). Tổng diện tích vật liệu inox dùng làm mặt đáy dưới và thành xung quanh được cố định bằng {s_coef}π m².'
                    ),
                    'stem': 'Để bể chứa đạt thể tích nước lớn nhất, bán kính đáy r phải bằng bao nhiêu mét?',
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'diagramSpec': {
                        'kind': 'cylinder_cone',
                        'titleVi': f'Bể trụ tròn xoay (r, h · S = {s_coef}π m²)',
                        'params': {
                            'hasCylinder': True,
                            'hasCone': False,
                            'radiusLabel': 'r',
                            'cylinderHeightLabel': 'h',
                            'constraintLabel': f'S = {s_coef}π m²',
                        },
                    },
                    'solution': {
                        'coreMethodVi': 'Rút chiều cao h theo bán kính r từ ràng buộc diện tích bề mặt, sau đó khảo sát đạo hàm hàm thể tích V(r).',
                        'stepByStepVi': [
                            f'Bước 1: Tổng diện tích S = πr² + 2πrh = {s_coef}π ⇒ 2rh = {s_coef} - r² ⇒ h = ({s_coef} - r²)/(2r) (với 0 < r < √{s_coef}).',
                            f'Bước 2: Thể tích bể V(r) = πr²h = (π/2)({s_coef}r - r³).',
                            f'Bước 3: Đạo hàm V\'(r) = (π/2)({s_coef} - 3r²) = 0 ⇔ r² = {a_r**2} ⇔ r = {a_r} m (V đổi dấu từ + sang - nên đạt GTLN).',
                        ],
                        'commonMistakeVi': 'Nhầm diện tích bể không nắp (πr² + 2πrh) thành hình trụ kín hai đáy (2πr² + 2πrh).',
                        'howToFixVi': 'Đọc kỹ chi tiết có nắp hay không nắp trước khi lập phương trình ràng buộc diện tích.',
                        'keyFormulaVi': 'S_không_nắp = πr² + 2πrh; V = πr²h.',
                    },
                }

            if archetype == 'dong_bien_ham_bac_ba_12':
                r_hi = rng.choice([2, 3, 4, 5, 6])
                c_shift = rng.randint(1, 9)
                # y = -x^3 + 3*r_hi*x^2 + c_shift => y' = -3x^2 + 6*r_hi*x > 0 <=> 0 < x < 2*r_hi
                two_r = 2 * r_hi
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [f'(0; {two_r})', f'(-∞; 0) và ({two_r}; +∞)', f'(-{two_r}; 0)', f'({r_hi}; +∞)'],
                    [
                        f'Chính xác: y\' = -3x² + {6 * r_hi}x > 0 ⇔ 0 < x < {two_r}, nên hàm số đồng biến trên (0; {two_r}).',
                        'Lỗi xét ngược dấu tam thức bậc hai có hệ số a = -3 < 0 (lấy khoảng nghịch biến thay vì đồng biến).',
                        'Lỗi đổi nhầm dấu nghiệm của đạo hàm.',
                        f'Lỗi quên nhân 2 khi giải -3x + {6 * r_hi} = 0.',
                    ],
                )
                return {
                    'archetypeKey': archetype,
                    'topic': 'khao_sat_ham_so',
                    'topicTitleVi': 'Tính đơn điệu của hàm số bậc ba',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần I · Chọn 1 đáp án',
                    'contextPassageVi': '',
                    'stem': f'Hàm số y = -x³ + {3 * r_hi}x² + {c_shift} đồng biến trên khoảng nào dưới đây?',
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Tính đạo hàm y\' và giải bất phương trình y\' > 0 theo quy tắc trong trái ngoài cùng.',
                        'stepByStepVi': [
                            f'Bước 1: Tính đạo hàm y\' = -3x² + {6 * r_hi}x.',
                            f'Bước 2: Cho y\' = 0 ⇔ x = 0 hoặc x = {two_r}.',
                            f'Bước 3: Vì hệ số bậc hai là -3 < 0 nên y\' > 0 trên khoảng (0; {two_r}).',
                        ],
                        'commonMistakeVi': 'Quên dấu âm của hệ số -3 trước x² khi xét dấu đạo hàm.',
                        'howToFixVi': 'Thử một điểm giữa khoảng như x = 1 vào y\' để kiểm tra dấu dương.',
                        'keyFormulaVi': 'y\'(x) > 0 ∀x ∈ (a; b) ⇒ hàm số đồng biến trên (a; b).',
                    },
                }

            if archetype == 'toa_do_vecto_oxyz_12':
                ax, ay, az = rng.randint(1, 5), rng.randint(-4, 2), rng.randint(1, 6)
                bx, by, bz = rng.randint(6, 11), rng.randint(3, 8), rng.randint(-3, 4)
                vx, vy, vz = bx - ax, by - ay, bz - az
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [
                        f'({vx}; {vy}; {vz})',
                        f'({-vx}; {-vy}; {-vz})',
                        f'({ax + bx}; {ay + by}; {az + bz})',
                        f'({(ax + bx) / 2:g}; {(ay + by) / 2:g}; {(az + bz) / 2:g})',
                    ],
                    [
                        f'Chính xác: Tọa độ vectơ AB lấy điểm cuối trừ điểm đầu: ({bx} - {ax}; {by} - ({ay}); {bz} - {az}) = ({vx}; {vy}; {vz}).',
                        'Lỗi lấy tọa độ điểm đầu A trừ điểm cuối B (ra vectơ BA thay vì AB).',
                        'Lỗi cộng tọa độ hai điểm thay vì trừ.',
                        'Lỗi tính tọa độ trung điểm đoạn AB thay vì vectơ AB.',
                    ],
                )
                return {
                    'archetypeKey': archetype,
                    'topic': 'vecto_khong_gian_oxyz',
                    'topicTitleVi': 'Vectơ và tọa độ vectơ trong không gian Oxyz',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần I · Chọn 1 đáp án',
                    'contextPassageVi': '',
                    'stem': f'Trong không gian Oxyz, cho hai điểm A({ax}; {ay}; {az}) và B({bx}; {by}; {bz}). Tọa độ của vectơ AB là:',
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Áp dụng quy tắc điểm cuối trừ điểm đầu cho từng thành phần hoành độ, tung độ, cao độ.',
                        'stepByStepVi': [
                            f'Bước 1: Ghi tọa độ A({ax}; {ay}; {az}) và B({bx}; {by}; {bz}).',
                            f'Bước 2: Vectơ AB = (x_B - x_A; y_B - y_A; z_B - z_A) = ({vx}; {vy}; {vz}).',
                        ],
                        'commonMistakeVi': 'Lấy điểm đầu trừ điểm cuối làm ngược dấu cả 3 tọa độ.',
                        'howToFixVi': 'Nhớ quy tắc: Vectơ AB = B trừ A ("sau trừ trước").',
                        'keyFormulaVi': 'AB = (x_B - x_A; y_B - y_A; z_B - z_A).',
                    },
                }

            if archetype == 'trong_tam_tam_giac_oxyz_12':
                gx, gy, gz = rng.randint(1, 5), rng.randint(-2, 4), rng.randint(2, 6)
                ax, ay, az = gx - 1, gy + 2, gz - 2
                bx, by, bz = gx + 3, gy - 1, gz + 1
                cx, cy, cz = 3 * gx - ax - bx, 3 * gy - ay - by, 3 * gz - az - bz
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [
                        f'G({gx}; {gy}; {gz})',
                        f'G({3 * gx}; {3 * gy}; {3 * gz})',
                        f'G({(ax + bx + cx) / 2:g}; {(ay + by + cy) / 2:g}; {(az + bz + cz) / 2:g})',
                        f'G({-gx}; {-gy}; {-gz})',
                    ],
                    [
                        f'Chính xác: Trọng tâm G có tọa độ trung bình cộng 3 đỉnh: G({gx}; {gy}; {gz}).',
                        'Lỗi cộng tọa độ 3 đỉnh nhưng quên chia 3.',
                        'Lỗi chia 2 (công thức trung điểm) thay vì chia 3 cho trọng tâm tam giác.',
                        'Lỗi đổi dấu tọa độ trọng tâm.',
                    ],
                )
                return {
                    'archetypeKey': archetype,
                    'topic': 'vecto_khong_gian_oxyz',
                    'topicTitleVi': 'Tọa độ trọng tâm tam giác trong không gian Oxyz',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần I · Chọn 1 đáp án',
                    'contextPassageVi': '',
                    'stem': (
                        f'Trong không gian Oxyz, cho tam giác ABC có A({ax}; {ay}; {az}), B({bx}; {by}; {bz}) '
                        f'và C({cx}; {cy}; {cz}). Tọa độ trọng tâm G của tam giác ABC là:'
                    ),
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Cộng tọa độ tương ứng của 3 đỉnh A, B, C rồi chia cho 3.',
                        'stepByStepVi': [
                            f'Bước 1: Tính tổng tọa độ 3 đỉnh: ({3 * gx}; {3 * gy}; {3 * gz}).',
                            f'Bước 2: Chia mỗi thành phần cho 3 được G({gx}; {gy}; {gz}).',
                        ],
                        'commonMistakeVi': 'Chia cho 2 thay vì chia cho 3.',
                        'howToFixVi': 'Tam giác có 3 đỉnh nên trọng tâm chia tổng tọa độ cho 3.',
                        'keyFormulaVi': 'G((x_A + x_B + x_C)/3; (y_A + y_B + y_C)/3; (z_A + z_B + z_C)/3).',
                    },
                }

            if archetype == 'chop_the_tich_12':
                ab = rng.choice([3, 4, 5, 6, 8, 9])
                bc = rng.choice([4, 6, 8, 10, 12])
                sa = rng.choice([3, 6, 9, 12, 15])
                # S_ABC = (1/2)*ab*bc, V = (1/3)*sa*S_ABC = (ab*bc*sa)//6
                v_chop = (ab * bc * sa) // 6
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [str(v_chop), str(v_chop * 3), str(v_chop * 2), str((ab + bc) * sa)],
                    [
                        f'Chính xác: S_ΔABC = (1/2)·{ab}·{bc} = {(ab * bc) // 2}; V = (1/3)·SA·S_ΔABC = (1/3)·{sa}·{(ab * bc) // 2} = {v_chop}.',
                        'Lỗi quên hệ số 1/3 trong công thức thể tích khối chóp!',
                        'Lỗi quên hệ số 1/2 khi tính diện tích tam giác vuông ABC tại B.',
                        'Lỗi lấy tổng hai cạnh góc vuông thay vì tích khi tính diện tích đáy.',
                    ],
                )
                return {
                    'archetypeKey': archetype,
                    'topic': 'khoi_da_dien',
                    'topicTitleVi': 'Thể tích khối chóp có cạnh bên vuông góc mặt đáy',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần I · Chọn 1 đáp án',
                    'contextPassageVi': '',
                    'stem': (
                        f'Cho hình chóp S.ABC có cạnh bên SA vuông góc với mặt phẳng đáy (ABC), SA = {sa}. '
                        f'Tam giác ABC vuông tại B có AB = {ab}, BC = {bc}. Thể tích khối chóp S.ABC bằng:'
                    ),
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'diagramSpec': {
                        'kind': 'space_pyramid',
                        'titleVi': f'Hình chóp S.ABC (SA ⊥ đáy, SA = {sa})',
                        'params': {
                            'apex': 'S',
                            'baseVertices': ['A', 'B', 'C'],
                            'altitudeLabel': f'SA = {sa}',
                            'baseEdges': [f'AB = {ab}', f'BC = {bc}'],
                        },
                    },
                    'solution': {
                        'coreMethodVi': 'Tính diện tích đáy tam giác vuông S_ABC = (1/2)AB·BC rồi nhân (1/3) chiều cao SA.',
                        'stepByStepVi': [
                            f'Bước 1: Tam giác ABC vuông tại B ⇒ S_ABC = (1/2) · {ab} · {bc} = {(ab * bc) // 2}.',
                            f'Bước 2: Do SA ⊥ (ABC) nên chiều cao khối chóp là h = SA = {sa}.',
                            f'Bước 3: Thể tích V = (1/3) · S_ABC · SA = (1/3) · {(ab * bc) // 2} · {sa} = {v_chop}.',
                        ],
                        'commonMistakeVi': 'Quên nhân hệ số 1/3 của khối chóp (nhầm sang khối lăng trụ).',
                        'howToFixVi': 'Ghi nhớ: Chóp có đỉnh nhọn ⇒ luôn có hệ số 1/3.',
                        'keyFormulaVi': 'V_chóp = (1/3) · S_đáy · h.',
                    },
                }

            if archetype == 'xac_suat_hau_nghiem_12':
                # Công thức Bayes hậu nghiệm có phân số tối giản đẹp
                p_a1 = rng.choice([60, 75, 80])
                p_a2 = 100 - p_a1
                d1 = rng.choice([2, 4])
                d2 = rng.choice([5, 8])
                num1 = p_a1 * d1
                denom = num1 + p_a2 * d2
                val_bayes = num1 / denom
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [
                        f'{val_bayes:.2f}',
                        f'{(p_a2 * d2) / denom:.2f}',
                        f'{denom / 10000.0:.4f}',
                        f'{d1 / (d1 + d2):.2f}',
                    ],
                    [
                        f'Chính xác: Theo định lý Bayes P(A₁|B) = ({p_a1}%·{d1}%) / ({p_a1}%·{d1}% + {p_a2}%·{d2}%) ≈ {val_bayes:.2f}.',
                        'Lỗi tính nhầm xác suất hậu nghiệm của kho II thay vì kho I.',
                        'Lỗi dừng lại ở công thức xác suất toàn phần P(B) mà quên chia để tìm xác suất có điều kiện P(A₁|B).',
                        'Lỗi bỏ qua tỷ trọng số lượng hàng của từng kho.',
                    ],
                )
                return {
                    'archetypeKey': archetype,
                    'topic': 'xac_suat_co_dieu_kien',
                    'topicTitleVi': 'Định lý Bayes & Xác suất hậu nghiệm',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần I · Chọn 1 đáp án',
                    'contextPassageVi': '',
                    'stem': (
                        f'Một trung tâm phân phối nhập {p_a1}% lô hàng từ kho I (tỷ lệ trầy vỏ {d1}%) và {p_a2}% từ kho II (tỷ lệ trầy vỏ {d2}%). '
                        'Kiểm tra ngẫu nhiên 1 kiện hàng thấy bị trầy vỏ; xác suất kiện hàng đó xuất phát từ kho I (làm tròn 2 chữ số thập phân) là:'
                    ),
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Tính P(B) bằng xác suất toàn phần rồi áp dụng công thức Bayes P(A₁|B) = P(A₁)P(B|A₁) / P(B).',
                        'stepByStepVi': [
                            f'Bước 1: Xác suất kiện hàng bị trầy vỏ P(B) = {p_a1 / 100:.2f}·{d1 / 100:.2f} + {p_a2 / 100:.2f}·{d2 / 100:.2f} = {denom / 10000:.4f}.',
                            f'Bước 2: Áp dụng Bayes: P(A₁|B) = ({p_a1 / 100:.2f}·{d1 / 100:.2f}) / {denom / 10000:.4f} ≈ {val_bayes:.2f}.',
                        ],
                        'commonMistakeVi': 'Bỏ quên tỷ lệ nhập hàng ban đầu P(A₁), P(A₂).',
                        'howToFixVi': 'Tử số là nhánh cần hỏi, mẫu số là tổng tất cả các nhánh dẫn tới biến cố đã xảy ra.',
                        'keyFormulaVi': 'P(A₁|B) = [P(A₁)·P(B|A₁)] / [P(A₁)·P(B|A₁) + P(A₂)·P(B|A₂)].',
                    },
                }

            if archetype == 'thong_ke_do_lech_chuan_12':
                sd = rng.choice([3, 4, 5, 6, 7, 8])
                var_s2 = sd * sd
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [str(sd), str(var_s2), f'{sd / 2:g}', str(sd * 2)],
                    [
                        f'Chính xác: Độ lệch chuẩn s = √(s²) = √{var_s2} = {sd}.',
                        'Lỗi giữ nguyên phương sai s² mà quên khai căn bậc hai!',
                        'Lỗi chia đôi thay vì lấy căn bậc hai của phương sai.',
                        'Lỗi nhân đôi căn bậc hai của phương sai.',
                    ],
                )
                return {
                    'archetypeKey': archetype,
                    'topic': 'mau_so_lieu_ghep_nhom',
                    'topicTitleVi': 'Phương sai và Độ lệch chuẩn của mẫu số liệu ghép nhóm',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần I · Chọn 1 đáp án',
                    'contextPassageVi': '',
                    'stem': (
                        f'Một mẫu số liệu ghép nhóm đo cự ly bay thử nghiệm (mét) có phương sai mẫu là s² = {var_s2}. '
                        'Độ lệch chuẩn s của mẫu số liệu ghép nhóm trên bằng:'
                    ),
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Độ lệch chuẩn bằng căn bậc hai số học của phương sai mẫu.',
                        'stepByStepVi': [
                            f'Bước 1: Xác định phương sai đã cho s² = {var_s2}.',
                            f'Bước 2: Độ lệch chuẩn s = √{var_s2} = {sd} (mét).',
                        ],
                        'commonMistakeVi': 'Nhầm phương sai s² với độ lệch chuẩn s.',
                        'howToFixVi': 'Độ lệch chuẩn có cùng đơn vị gốc (mét) nên phải lấy căn bậc hai của phương sai (mét²).',
                        'keyFormulaVi': 's = √(s²).',
                    },
                }

            if archetype == 'mat_cau_oxyz_12':
                ix, iy, iz = rng.randint(1, 5), rng.randint(-4, -1), rng.randint(2, 6)
                r_rad = rng.choice([3, 4, 5, 6, 7])
                r_sq = r_rad * r_rad
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [
                        f'I({ix}; {iy}; {iz}), R = {r_rad}',
                        f'I({-ix}; {-iy}; {-iz}), R = {r_rad}',
                        f'I({ix}; {iy}; {iz}), R = {r_sq}',
                        f'I({-ix}; {-iy}; {-iz}), R = {r_sq}',
                    ],
                    [
                        f'Chính xác: Đối chiếu (x - a)² + (y - b)² + (z - c)² = R² ⇒ tâm I({ix}; {iy}; {iz}) và R = √{r_sq} = {r_rad}.',
                        'Lỗi không đổi dấu tọa độ tâm trong các bình phương (x - a)².',
                        f'Lỗi quên lấy căn bậc hai vế phải R² = {r_sq}!',
                        'Lỗi kép: vừa sai dấu tọa độ tâm vừa quên lấy căn bán kính.',
                    ],
                )
                return {
                    'archetypeKey': archetype,
                    'topic': 'vecto_khong_gian_oxyz',
                    'topicTitleVi': 'Phương trình Mặt cầu trong không gian Oxyz',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần I · Chọn 1 đáp án',
                    'contextPassageVi': '',
                    'stem': (
                        f'Trong không gian Oxyz, mặt cầu (S): (x - {ix})² + (y + {abs(iy)})² + (z - {iz})² = {r_sq} '
                        'có tọa độ tâm I và bán kính R là:'
                    ),
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'diagramSpec': {
                        'kind': 'space_oxyz',
                        'titleVi': f'Tâm mặt cầu I({ix}; {iy}; {iz}) trong Oxyz',
                        'params': {
                            'points': [{'name': 'I', 'x': ix, 'y': iy, 'z': iz, 'label': f'I({ix}; {iy}; {iz})'}],
                        },
                    },
                    'solution': {
                        'coreMethodVi': 'Đưa về dạng chuẩn (x - a)² + (y - b)² + (z - c)² = R² để đọc I(a; b; c) và R = √(R²).',
                        'stepByStepVi': [
                            f'Bước 1: Viết lại (y + {abs(iy)})² = (y - ({iy}))² ⇒ tâm I({ix}; {iy}; {iz}).',
                            f'Bước 2: Bán kính R = √{r_sq} = {r_rad}.',
                        ],
                        'commonMistakeVi': 'Quên khai căn R² hoặc quên đổi dấu khi gặp (y + b)².',
                        'howToFixVi': 'Cho từng biểu thức trong ngoặc bằng 0 để tìm đúng hoành, tung, cao độ tâm I.',
                        'keyFormulaVi': '(x - a)² + (y - b)² + (z - c)² = R² ⇒ I(a; b; c), R > 0.',
                    },
                }

            if archetype == 'khoang_cach_mp_oxyz_12':
                # Dùng bộ pháp tuyến độ dài 3: (2, -1, 2) hoặc (1, 2, -2)
                nx, ny, nz = rng.choice([(2, -1, 2), (1, 2, -2), (2, 2, -1)])
                px, py, pz = rng.randint(1, 4), rng.randint(1, 4), rng.randint(1, 5)
                dist_k = rng.choice([2, 3, 4, 5])
                # Chọn D sao cho |nx*px + ny*py + nz*pz + D| = 3 * dist_k
                dot_val = nx * px + ny * py + nz * pz
                d_const = 3 * dist_k - dot_val
                ny_s = f'+ {ny}y' if ny > 0 else f'- {abs(ny)}y'
                nz_s = f'+ {nz}z' if nz > 0 else f'- {abs(nz)}z'
                d_s = f'+ {d_const}' if d_const > 0 else (f'- {abs(d_const)}' if d_const < 0 else '')
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [str(dist_k), str(3 * dist_k), f'{dist_k / 3:.2f}', str(dist_k + 2)],
                    [
                        f'Chính xác: d(M,(P)) = |{nx}·{px} + ({ny})·{py} + ({nz})·{pz} + ({d_const})| / √({nx}² + ({ny})² + ({nz})²) = {3 * dist_k}/3 = {dist_k}.',
                        'Lỗi quên chia cho độ dài vectơ pháp tuyến √(A² + B² + C²) = 3!',
                        'Lỗi chia cho A² + B² + C² = 9 thay vì căn bậc hai bằng 3.',
                        'Lỗi tính nhầm dấu hằng số tự do trên tử số.',
                    ],
                )
                return {
                    'archetypeKey': archetype,
                    'topic': 'vecto_khong_gian_oxyz',
                    'topicTitleVi': 'Khoảng cách từ một điểm đến mặt phẳng trong Oxyz',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần I · Chọn 1 đáp án',
                    'contextPassageVi': '',
                    'stem': (
                        f'Trong không gian Oxyz, khoảng cách từ điểm M({px}; {py}; {pz}) '
                        f'đến mặt phẳng (P): {nx}x {ny_s} {nz_s} {d_s} = 0 bằng:'.replace('  ', ' ')
                    ),
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'diagramSpec': {
                        'kind': 'space_oxyz',
                        'titleVi': f'Điểm M({px}; {py}; {pz}) trong hệ trục Oxyz',
                        'params': {
                            'points': [{'name': 'M', 'x': px, 'y': py, 'z': pz, 'label': f'M({px}; {py}; {pz})'}],
                        },
                    },
                    'solution': {
                        'coreMethodVi': 'Thay tọa độ điểm M vào trị tuyệt đối vế trái phương trình mặt phẳng rồi chia độ dài VTPT.',
                        'stepByStepVi': [
                            f'Bước 1: Tử số |{nx}·{px} + ({ny})·{py} + ({nz})·{pz} + ({d_const})| = {3 * dist_k}.',
                            f'Bước 2: Mẫu số √({nx}² + ({ny})² + ({nz})²) = √9 = 3.',
                            f'Bước 3: Khoảng cách d(M, (P)) = {3 * dist_k} / 3 = {dist_k}.',
                        ],
                        'commonMistakeVi': 'Quên căn bậc hai ở mẫu số hoặc bỏ dấu giá trị tuyệt đối ở tử số.',
                        'howToFixVi': 'Tính riêng độ dài vectơ pháp tuyến |n| = √(A² + B² + C²) trước khi lập tỉ số.',
                        'keyFormulaVi': 'd(M, (P)) = |Ax₀ + By₀ + Cz₀ + D| / √(A² + B² + C²).',
                    },
                }

            if archetype == 'cap_so_cong_12':
                u1 = rng.randint(3, 12)
                d_step = rng.randint(2, 6)
                n_term = rng.randint(8, 15)
                un = u1 + (n_term - 1) * d_step
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [str(un), str(u1 + n_term * d_step), str(u1 * (d_step ** (n_term - 1))), str(un - d_step)],
                    [
                        f'Chính xác: u_{n_term} = u₁ + ({n_term} - 1)d = {u1} + {n_term - 1}·{d_step} = {un}.',
                        f'Lỗi nhân n·d thay vì (n - 1)·d (thừa 1 công sai d = {d_step})!',
                        'Lỗi áp dụng nhầm công thức cấp số nhân cho cấp số cộng.',
                        'Lỗi trừ bớt thêm 1 khoảng công sai (dùng n - 2 thay vì n - 1).',
                    ],
                )
                return {
                    'archetypeKey': archetype,
                    'topic': 'cap_so_cong_nhan',
                    'topicTitleVi': 'Cấp số cộng & Quy luật số hạng tổng quát',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần I · Chọn 1 đáp án',
                    'contextPassageVi': '',
                    'stem': (
                        f'Cho cấp số cộng (u_n) có số hạng đầu u₁ = {u1} và công sai d = {d_step}. '
                        f'Giá trị của số hạng thứ {n_term} (u_{n_term}) bằng:'
                    ),
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Áp dụng công thức số hạng tổng quát cấp số cộng u_n = u₁ + (n - 1)d.',
                        'stepByStepVi': [
                            f'Bước 1: Xác định u₁ = {u1}, d = {d_step}, n = {n_term}.',
                            f'Bước 2: u_{n_term} = {u1} + ({n_term} - 1)·{d_step} = {un}.',
                        ],
                        'commonMistakeVi': 'Quên trừ 1 ở hệ số (n - 1) trước công sai d.',
                        'howToFixVi': 'Kiểm tra nhanh với n = 1 thì u₁ + (1 - 1)d = u₁ đúng khớp.',
                        'keyFormulaVi': 'u_n = u₁ + (n - 1)d.',
                    },
                }

            if archetype == 'nguyen_ham_12':
                a_c = rng.choice([3, 6, 9, 12])
                b_c = rng.choice([2, 4, 8, 10])
                f0 = rng.randint(1, 7)
                x_eval = rng.choice([1, 2, 3])
                # f'(x) = a_c * x^2 - b_c * x => F(x) = (a_c/3)x^3 - (b_c/2)x^2 + f0
                ans = (a_c // 3) * (x_eval**3) - (b_c // 2) * (x_eval**2) + f0
                w1 = a_c * (x_eval**3) - b_c * (x_eval**2) + f0
                w2 = (a_c // 3) * (x_eval**3) + (b_c // 2) * (x_eval**2) + f0
                w3 = ans - f0
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [str(ans), str(w1), str(w2), str(w3)],
                    [
                        f'Chính xác: F(x) = {a_c // 3}x³ - {b_c // 2}x² + C; từ F(0) = {f0} ⇒ C = {f0} ⇒ F({x_eval}) = {ans}.',
                        'Lỗi quên chia số mũ mới khi lấy nguyên hàm của x² và x!',
                        'Lỗi đổi nhầm dấu trừ thành dấu cộng ở hạng tử bậc hai.',
                        f'Lỗi bỏ quên hằng số tích phân C = F(0) = {f0}!',
                    ],
                )
                return {
                    'topic': 'nguyen_ham_tich_phan',
                    'topicTitleVi': 'Nguyên hàm – Tích phân & Bài toán giá trị biên',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án (Nguyên hàm – Tích phân)',
                    'contextPassageVi': '',
                    'stem': (
                        f'Cho hàm số F(x) là một nguyên hàm của hàm số f(x) = {a_c}x² - {b_c}x trên ℝ '
                        f'thỏa mãn điều kiện biên F(0) = {f0}. Giá trị của F({x_eval}) bằng:'
                    ),
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Tìm họ nguyên hàm F(x) = ∫f(x)dx + C, thay điều kiện biên F(0) để khóa hằng số C.',
                        'stepByStepVi': [
                            f'Bước 1: F(x) = ∫({a_c}x² - {b_c}x)dx = {a_c // 3}x³ - {b_c // 2}x² + C.',
                            f'Bước 2: Thay x = 0: F(0) = C = {f0}.',
                            f'Bước 3: Suy ra F({x_eval}) = {a_c // 3}·{x_eval}³ - {b_c // 2}·{x_eval}² + {f0} = {ans}.',
                        ],
                        'commonMistakeVi': 'Quên cộng hằng số C hoặc nhầm nguyên hàm sang đạo hàm.',
                        'howToFixVi': 'Luôn viết "+ C" ngay khi bỏ dấu nguyên hàm rồi thay điểm đã biết vào trước.',
                        'keyFormulaVi': '∫xⁿdx = xⁿ⁺¹/(n+1) + C.',
                    },
                }

            if archetype == 'khao_sat_ham_so_12':
                m_root = rng.choice([2, 3, 4, 5])
                c_val = rng.randint(1, 6)
                # y = x^3 - 3*m_root*x^2 + c_val => y' = 3x^2 - 6*m_root*x = 0 => x=0 (CĐ), x=2*m_root (CT)
                x_ct = 2 * m_root
                y_ct = (x_ct**3) - 3 * m_root * (x_ct**2) + c_val
                y_cd = c_val
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [str(y_ct), str(y_cd), str(x_ct), str(-y_ct)],
                    [
                        f'Chính xác: y\' = 3x² - {6 * m_root}x = 0 ⇔ x = 0 hoặc x = {x_ct}; bảng biến thiên cho giá trị cực tiểu y_CT = y({x_ct}) = {y_ct}.',
                        f'Lỗi nhầm giá trị CỰC ĐẠI y(0) = {y_cd} thành giá trị cực tiểu!',
                        f'Lỗi nhầm ĐIỂM cực tiểu của hàm số (x = {x_ct}) với GIÁ TRỊ cực tiểu y_CT = {y_ct}!',
                        'Lỗi đổi nhầm dấu khi thay x vào biểu thức bậc ba.',
                    ],
                )
                return {
                    'topic': 'khao_sat_ham_so',
                    'topicTitleVi': 'Ứng dụng đạo hàm & Cực trị hàm số bậc ba',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án (Khảo sát hàm số)',
                    'contextPassageVi': '',
                    'stem': f'Giá trị cực tiểu y_CT của hàm số y = x³ - {3 * m_root}x² + {c_val} bằng:',
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Giải y\' = 0 tìm nghiệm, xét dấu y\' (hoặc y\'\') để phân biệt điểm cực tiểu x_CT và tính y(x_CT).',
                        'stepByStepVi': [
                            f'Bước 1: Tính đạo hàm y\' = 3x² - {6 * m_root}x; cho y\' = 0 ⇔ x = 0 hoặc x = {x_ct}.',
                            f'Bước 2: y\'\'(x) = 6x - {6 * m_root} ⇒ y\'\'({x_ct}) = {6 * m_root} > 0 nên x = {x_ct} là điểm cực tiểu.',
                            f'Bước 3: Giá trị cực tiểu y_CT = y({x_ct}) = {x_ct}³ - {3 * m_root}·{x_ct}² + {c_val} = {y_ct}.',
                        ],
                        'commonMistakeVi': 'Nhầm lẫn giữa "điểm cực tiểu x" của hàm số và "giá trị cực tiểu y".',
                        'howToFixVi': 'Gạch chân cụm "Giá trị cực tiểu" ⇒ kết quả bắt buộc là tung độ y = f(x_CT).',
                        'keyFormulaVi': 'y\'(x₀)=0 và y\'\'(x₀)>0 ⇒ x₀ là điểm cực tiểu, y_CT = f(x₀).',
                    },
                }

            if archetype == 'xac_suat_bayes_12':
                p_m1 = rng.choice([60, 70, 80])
                p_m2 = 100 - p_m1
                def1 = rng.choice([2, 3, 4])
                def2 = rng.choice([5, 6, 8])
                # P(Phế phẩm) = (p_m1*def1 + p_m2*def2) / 10000
                num_total = p_m1 * def1 + p_m2 * def2
                p_total = num_total / 10000.0
                w_add = (def1 + def2) / 100.0
                w_m1 = (p_m1 * def1) / 10000.0
                w_avg = (def1 + def2) / 200.0
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [f'{p_total:.4f}', f'{w_add:.4f}', f'{w_m1:.4f}', f'{w_avg:.4f}'],
                    [
                        f'Chính xác: Theo công thức xác suất toàn phần P(B) = {p_m1}%·{def1}% + {p_m2}%·{def2}% = {p_total:.4f}.',
                        'Lỗi cộng trực tiếp hai tỷ lệ phế phẩm mà quên nhân trọng số sản lượng từng dây chuyền!',
                        'Lỗi chỉ tính nhánh dây chuyền I mà bỏ sót nhánh dây chuyền II.',
                        'Lỗi lấy trung bình cộng giản đơn khi hai dây chuyền có tỷ trọng khác nhau.',
                    ],
                )
                return {
                    'topic': 'xac_suat_co_dieu_kien',
                    'topicTitleVi': 'Xác suất có điều kiện & Công thức Xác suất toàn phần – Bayes',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án (Xác suất toàn phần)',
                    'contextPassageVi': '',
                    'stem': (
                        f'Một nhà máy linh kiện có hai dây chuyền: dây chuyền I sản xuất {p_m1}% tổng sản lượng (tỷ lệ lỗi {def1}%), '
                        f'dây chuyền II sản xuất {p_m2}% tổng sản lượng (tỷ lệ lỗi {def2}%). Lấy ngẫu nhiên 1 linh kiện của nhà máy, '
                        'xác suất để linh kiện đó bị lỗi là:'
                    ),
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Áp dụng công thức xác suất toàn phần cho hệ đầy đủ 2 biến cố {A₁, A₂}.',
                        'stepByStepVi': [
                            f'Bước 1: Gọi A₁, A₂ là biến cố linh kiện thuộc dây chuyền I ({p_m1 / 100:.2f}) và II ({p_m2 / 100:.2f}).',
                            f'Bước 2: Xác suất lỗi có điều kiện P(B|A₁) = {def1 / 100:.2f}, P(B|A₂) = {def2 / 100:.2f}.',
                            f'Bước 3: P(B) = P(A₁)P(B|A₁) + P(A₂)P(B|A₂) = {p_total:.4f}.',
                        ],
                        'commonMistakeVi': 'Lấy trung bình cộng tỷ lệ lỗi mà bỏ qua tỷ trọng sản lượng từng dây chuyền.',
                        'howToFixVi': 'Vẽ sơ đồ cây 2 nhánh, nhân dọc từng nhánh rồi cộng các kết quả lại.',
                        'keyFormulaVi': 'P(B) = P(A₁)·P(B|A₁) + P(A₂)·P(B|A₂).',
                    },
                }

            if archetype == 'thong_ke_ghep_nhom_12':
                q1_val = rng.randint(14, 22)
                dq = rng.randint(6, 15)
                q3_val = q1_val + dq
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [str(dq), str(q1_val + q3_val), f'{dq / 2:.1f}', str(q3_val)],
                    [
                        f'Chính xác: Khoảng tứ phân vị Δ_Q = Q₃ - Q₁ = {q3_val} - {q1_val} = {dq}.',
                        'Lỗi cộng Q₃ + Q₁ thay vì lấy hiệu Q₃ - Q₁!',
                        'Lỗi chia đôi hiệu số (nhầm sang độ lệch tứ phân vị nửa khoảng).',
                        'Lỗi trả lời nhầm giá trị Q₃ thay vì khoảng tứ phân vị Δ_Q.',
                    ],
                )
                return {
                    'topic': 'mau_so_lieu_ghep_nhom',
                    'topicTitleVi': 'Các số đặc trưng đo mức độ phân tán mẫu số liệu ghép nhóm',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án (Thống kê ghép nhóm)',
                    'contextPassageVi': '',
                    'stem': (
                        f'Khảo sát thời gian tự học mỗi sáng (phút) của học sinh khối 12 thu được mẫu số liệu ghép nhóm '
                        f'có tứ phân vị thứ nhất Q₁ = {q1_val} và tứ phân vị thứ ba Q₃ = {q3_val}. Khoảng tứ phân vị Δ_Q của mẫu số liệu bằng:'
                    ),
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Sử dụng định nghĩa khoảng tứ phân vị Δ_Q = Q₃ - Q₁ đo độ phân tán 50% số liệu trung tâm.',
                        'stepByStepVi': [
                            f'Bước 1: Đọc hai giá trị tứ phân vị đã cho: Q₁ = {q1_val} và Q₃ = {q3_val}.',
                            f'Bước 2: Áp dụng công thức Δ_Q = Q₃ - Q₁ = {q3_val} - {q1_val} = {dq}.',
                        ],
                        'commonMistakeVi': 'Nhầm khoảng tứ phân vị Δ_Q = Q₃ - Q₁ với khoảng biến thiên R hoặc chia đôi.',
                        'howToFixVi': 'Nhớ gọn: Khoảng = Hiệu hai mốc đầu-cuối (Δ_Q = Q₃ - Q₁).',
                        'keyFormulaVi': 'Δ_Q = Q₃ - Q₁.',
                    },
                }

            if archetype in {'logarit_11', 'cap_so_11'}:
                base_a = rng.choice([2, 3, 5])
                k_exp = rng.choice([3, 4] if base_a == 2 else [2, 3])
                shift = rng.randint(1, 6)
                rhs_val = (base_a**k_exp)
                x_sol = rhs_val + shift
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [f'x = {x_sol}', f'x = {base_a * k_exp + shift}', f'x = {rhs_val - shift}', f'x = {k_exp + shift}'],
                    [
                        f'Chính xác: ĐKXĐ x > {shift}; log_{base_a}(x - {shift}) = {k_exp} ⇔ x - {shift} = {base_a}^{k_exp} = {rhs_val} ⇔ x = {x_sol}.',
                        f'Lỗi nhầm lũy thừa {base_a}^{k_exp} thành phép nhân {base_a}×{k_exp}!',
                        f'Lỗi chuyển vế -{shift} không đổi dấu thành +{shift}.',
                        'Lỗi bỏ cơ số lôgarit trực tiếp mà không đội mũ.',
                    ],
                )
                return {
                    'topic': 'mu_va_logarit',
                    'topicTitleVi': 'Phương trình Mũ & Lôgarit (Trọng tâm Lớp 11)',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án (Mũ – Lôgarit)',
                    'contextPassageVi': '',
                    'stem': f'Nghiệm của phương trình log_{base_a}(x - {shift}) = {k_exp} là:',
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Đặt điều kiện xác định biểu thức trong log > 0 rồi đội mũ cơ số a^k.',
                        'stepByStepVi': [
                            f'Bước 1: Điều kiện xác định: x - {shift} > 0 ⇔ x > {shift}.',
                            f'Bước 2: Phương trình ⇔ x - {shift} = {base_a}^{k_exp} = {rhs_val}.',
                            f'Bước 3: Giải ra x = {rhs_val} + {shift} = {x_sol} (thỏa ĐKXĐ).',
                        ],
                        'commonMistakeVi': 'Nhầm a^k thành a·k hoặc quên đối chiếu điều kiện xác định.',
                        'howToFixVi': 'Luôn ghi ĐKXĐ ở dòng đầu tiên và nhẩm đúng lũy thừa cơ số.',
                        'keyFormulaVi': 'log_a(f(x)) = b ⇔ f(x) = a^b (với f(x) > 0).',
                    },
                }

            if archetype in {'parabol_10', 'to_hop_10'}:
                h_x = rng.randint(1, 5)
                k_y = rng.randint(-6, 4)
                # y = (x - h_x)^2 + k_y = x^2 - 2*h_x*x + (h_x^2 + k_y)
                b_coef = -2 * h_x
                c_coef = h_x * h_x + k_y
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [f'I({h_x}; {k_y})', f'I({-h_x}; {k_y})', f'I({2 * h_x}; {c_coef})', f'I({h_x}; {c_coef})'],
                    [
                        f'Chính xác: Hoành độ đỉnh x_I = -b/(2a) = {h_x}; tung độ đỉnh y_I = y({h_x}) = {k_y} ⇒ I({h_x}; {k_y}).',
                        'Lỗi quên dấu trừ trong công thức hoành độ đỉnh x_I = -b/(2a)!',
                        'Lỗi quên chia 2a ở hoành độ đỉnh.',
                        'Lỗi lấy hệ số tự do c làm tung độ đỉnh thay vì tính f(x_I).',
                    ],
                )
                sign_c = f'+ {c_coef}' if c_coef >= 0 else f'- {abs(c_coef)}'
                return {
                    'topic': 'ham_so_bac_hai_10',
                    'topicTitleVi': 'Hàm số bậc hai & Đồ thị Parabol (Trọng tâm Lớp 10)',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án (Hàm số bậc hai)',
                    'contextPassageVi': '',
                    'stem': f'Trong mặt phẳng Oxy, tọa độ đỉnh I của parabol (P): y = x² - {2 * h_x}x {sign_c} là:',
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Tính hoành độ đỉnh x_I = -b/(2a) rồi thay vào hàm số tìm tung độ y_I.',
                        'stepByStepVi': [
                            f'Bước 1: Xác định hệ số a = 1, b = {b_coef}, c = {c_coef}.',
                            f'Bước 2: Hoành độ đỉnh x_I = -({b_coef}) / (2·1) = {h_x}.',
                            f'Bước 3: Tung độ đỉnh y_I = {h_x}² - {2 * h_x}·{h_x} {sign_c} = {k_y} ⇒ I({h_x}; {k_y}).',
                        ],
                        'commonMistakeVi': 'Quên dấu trừ ở công thức -b/(2a).',
                        'howToFixVi': 'Kiểm tra lại bằng cách đưa về bình phương đúng y = (x - x_I)² + y_I.',
                        'keyFormulaVi': 'Đỉnh Parabol I(-b/(2a); -Δ/(4a)).',
                    },
                }

            if archetype == 'vecto_oxy_10':
                ax, ay = rng.randint(1, 5), rng.randint(1, 4)
                ux, uy = rng.choice([(3, 4), (4, 3), (6, 8), (5, 12)])
                bx, by = ax + ux, ay + uy
                ab_len = int((ux * ux + uy * uy) ** 0.5)
                opts, diags, c_i = _shuffle_mcq_options(
                    rng,
                    [
                        f'{ab_len}',
                        f'{ux + uy}',
                        f'{ab_len + 2}',
                        f'{abs(bx - ay) + 1}',
                    ],
                    [
                        f'Chính xác: vectơ AB = ({ux}; {uy}) ⇒ |AB| = √({ux}² + {uy}²) = {ab_len}.',
                        'Lỗi cộng trực tiếp hai tọa độ hoành và tung thay vì dùng định lý Pythagore!',
                        'Lỗi tính nhầm độ dài sau khi khai căn.',
                        'Lỗi trừ nhầm tọa độ giữa hai điểm A và B.',
                    ],
                )
                return {
                    'topic': 'he_thuc_luong_vecto',
                    'topicTitleVi': 'Tọa độ vectơ & Độ dài đoạn thẳng (Toán 10)',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'examPart': 1,
                    'examPartLabelVi': 'Phần 1 · Chọn 1 đáp án',
                    'contextPassageVi': '',
                    'stem': f'Trong mặt phẳng tọa độ Oxy, cho hai điểm A({ax}; {ay}) và B({bx}; {by}). Độ dài đoạn thẳng AB bằng:',
                    'options': opts,
                    'correctIndex': c_i,
                    'optionDiagnosticsVi': diags,
                    'solution': {
                        'coreMethodVi': 'Tính vectơ AB = (x_B - x_A; y_B - y_A), sau đó tính |AB| = √(x² + y²).',
                        'stepByStepVi': [
                            f'Bước 1: Vectơ AB = ({bx} - {ax}; {by} - {ay}) = ({ux}; {uy}).',
                            f'Bước 2: Độ dài AB = √({ux}² + {uy}²) = {ab_len}.',
                        ],
                        'commonMistakeVi': 'Cộng hai bình phương rồi quên khai căn hoặc cộng trực tiếp |ux| + |uy|.',
                        'howToFixVi': 'Viết vectơ AB trước khi thay vào công thức căn bậc hai tổng bình phương.',
                        'keyFormulaVi': 'AB = √((x_B - x_A)² + (y_B - y_A)²).',
                    },
                }

            # Mặt phẳng / Mặt cầu Oxyz có tham số ngẫu nhiên mới hoàn toàn (không bao giờ lặp câu A(1;0;1)!)
            nx = rng.choice([1, 2, 3])
            ny = rng.choice([-2, -1, 2, 3])
            nz = rng.choice([1, 2, 4])
            mx = rng.choice([x for x in range(1, 6) if x != nx])
            my = rng.choice([-3, -2, -1, 1, 2, 3, 4])
            mz = rng.randint(1, 4)
            d_val = -(nx * mx + ny * my + nz * mz)
            if d_val == 0:
                mz += 1
                d_val = -(nx * mx + ny * my + nz * mz)
            d_str = f'+ {d_val}' if d_val > 0 else f'- {abs(d_val)}'
            w_d_str = f'+ {-d_val}' if -d_val > 0 else f'- {abs(d_val)}'
            ny_s = f'+ {ny}y' if ny > 0 else f'- {abs(ny)}y'
            my_s = f'+ {my}y' if my > 0 else f'- {abs(my)}y'
            opts, diags, c_i = _shuffle_mcq_options(
                rng,
                [
                    f'{nx}x {ny_s} + {nz}z {d_str} = 0'.replace('  ', ' '),
                    f'{nx}x {ny_s} + {nz}z {w_d_str} = 0'.replace('  ', ' '),
                    f'{mx}x {my_s} + {mz}z {d_str} = 0'.replace('  ', ' '),
                    f'{nx}x {ny_s} - {nz}z {d_str} = 0'.replace('  ', ' '),
                ],
                [
                    f'Chính xác: {nx}(x - {mx}) + ({ny})(y - {my}) + {nz}(z - {mz}) = 0 ⇔ {nx}x {ny_s} + {nz}z {d_str} = 0.',
                    'Lỗi ngược dấu hằng số tự do D khi khai triển A(x - x₀) + B(y - y₀) + C(z - z₀) = 0!',
                    'Lỗi gắn nhầm tọa độ điểm đi qua M làm vectơ pháp tuyến của mặt phẳng!',
                    'Lỗi đổi sai dấu thành phần cao độ z của vectơ pháp tuyến.',
                ],
            )
            return {
                'topic': 'vecto_khong_gian_oxyz',
                'topicTitleVi': 'Phương trình Mặt phẳng trong không gian Oxyz',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'MULTIPLE_CHOICE',
                'examPart': 1,
                'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án (Phương trình mặt phẳng)',
                'contextPassageVi': '',
                'stem': (
                    f'Trong không gian Oxyz, phương trình mặt phẳng (P) đi qua điểm M({mx}; {my}; {mz}) '
                    f'và nhận vectơ n = ({nx}; {ny}; {nz}) làm vectơ pháp tuyến là:'
                ),
                'options': opts,
                'correctIndex': c_i,
                'optionDiagnosticsVi': diags,
                'solution': {
                    'coreMethodVi': 'Áp dụng phương trình tổng quát mặt phẳng A(x - x₀) + B(y - y₀) + C(z - z₀) = 0.',
                    'stepByStepVi': [
                        f'Bước 1: Mặt phẳng qua M({mx}; {my}; {mz}), VTPT n = ({nx}; {ny}; {nz}).',
                        f'Bước 2: Lập phương trình: {nx}(x - {mx}) + ({ny})(y - ({my})) + {nz}(z - {mz}) = 0.',
                        f'Bước 3: Thu gọn hằng số tự do D = {d_val} ⇒ thu được phương trình chuẩn.',
                    ],
                    'commonMistakeVi': 'Lấy D = Ax₀ + By₀ + Cz₀ thay vì D = -(Ax₀ + By₀ + Cz₀).',
                    'howToFixVi': 'Thay lại tọa độ điểm M vào phương trình vừa chọn xem vế trái có bằng 0 hay không.',
                    'keyFormulaVi': 'A(x - x₀) + B(y - y₀) + C(z - z₀) = 0.',
                },
            }

        if q_format == 'TRUE_FALSE':
            if grade_num == '10':
                tf_pool = ['tf_ham_so_bac_hai_10']
            elif grade_num == '11':
                tf_pool = ['tf_tang_truong_mu_12']
            else:
                tf_pool = [
                    'tf_loi_nhuan_12',
                    'tf_khao_sat_bac_ba_12',
                    'tf_oxyz_uav_12',
                    'tf_tang_truong_mu_12',
                    'tf_chuyen_dong_phanh_12',
                    'tf_bayes_sang_loc_12',
                ]
            tf_pool = _filter_pool_by_allowed_topics(
                tf_pool, target_topic=topic, allowed_topics=allowed_topics
            )
            tf_arch = _pick_unused_archetype(
                rng, tf_pool, slot_index=slot_index, used_archetypes=used_archetypes
            )
            if tf_arch == 'tf_ham_so_bac_hai_10':
                xv = rng.randint(2, 5)
                yv = rng.randint(4, 16)
                b_coef = 2 * xv
                c_coef = yv - xv * xv
                sign_c = f'+ {c_coef}' if c_coef >= 0 else f'- {abs(c_coef)}'
                y_at_1 = -1 + b_coef + c_coef
                return {
                    'archetypeKey': tf_arch,
                    'topic': 'ham_so_bac_hai',
                    'topicTitleVi': 'Hàm số bậc hai & Bảng biến thiên Parabol',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'TRUE_FALSE',
                    'examPart': 2,
                    'examPartLabelVi': 'Phần 2 · Đúng / Sai 4 ý',
                    'contextPassageVi': '',
                    'stem': f'Cho hàm số bậc hai f(x) = -x² + {b_coef}x {sign_c}. Xét tính Đúng / Sai của 4 mệnh đề sau:',
                    'statements': [
                        {'key': 'a', 'textVi': f'Trục đối xứng của đồ thị parabol là đường thẳng x = {xv}.', 'isTrue': True, 'explanationVi': f'a) Đúng: x = -b/(2a) = -{b_coef}/(-2) = {xv}.'},
                        {'key': 'b', 'textVi': f'Giá trị lớn nhất của hàm số trên R bằng {yv}.', 'isTrue': True, 'explanationVi': f'b) Đúng: Vì a = -1 < 0 nên đỉnh I({xv}; {yv}) là điểm cao nhất ⇒ max f(x) = {yv}.'},
                        {'key': 'c', 'textVi': f'Hàm số đồng biến trên khoảng ({xv}; +∞).', 'isTrue': False, 'explanationVi': f'c) Sai: Vì a = -1 < 0 nên hàm số đồng biến trên (-∞; {xv}) và nghịch biến trên ({xv}; +∞).'},
                        {'key': 'd', 'textVi': f'Giá trị f(1) bằng {y_at_1 + 3}.', 'isTrue': False, 'explanationVi': f'd) Sai: f(1) = -1 + {b_coef} + ({c_coef}) = {y_at_1}.'},
                    ],
                    'solution': {
                        'coreMethodVi': 'Xác định đỉnh I(-b/(2a); f(-b/(2a))) và dựa vào dấu hệ số a = -1 để kết luận chiều biến thiên.',
                        'stepByStepVi': [
                            f'Bước 1: Trục đối xứng x = {xv}, tung độ đỉnh f({xv}) = {yv} ⇒ a) Đúng, b) Đúng.',
                            f'Bước 2: Hệ số a = -1 < 0 nên parabol úp xuống: nghịch biến trên ({xv}; +∞) ⇒ c) Sai.',
                            f'Bước 3: Thay x = 1 vào công thức được f(1) = {y_at_1} ⇒ d) Sai.',
                        ],
                        'commonMistakeVi': 'Nhầm chiều biến thiên của parabol a < 0 với parabol a > 0.',
                        'howToFixVi': 'Vẽ nhanh nét parabol úp xuống quanh đỉnh x = -b/(2a) trước khi xét đơn điệu.',
                        'keyFormulaVi': 'y = ax² + bx + c: đỉnh x_I = -b/(2a).',
                    },
                }
            if tf_arch == 'tf_loi_nhuan_12':
                q_opt = rng.randint(12, 95)
                fixed_cost = rng.randint(40, 190)
                p_max = (q_opt**2) - fixed_cost
                p_at_10 = -100 + 2 * q_opt * 10 - fixed_cost
                return {
                    'archetypeKey': tf_arch,
                    'topic': 'khao_sat_ham_so',
                    'topicTitleVi': 'Ứng dụng đạo hàm tối ưu lợi nhuận sản xuất thực tế',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'TRUE_FALSE',
                    'examPart': 2,
                    'examPartLabelVi': 'Phần II · Đúng / Sai 4 ý',
                    'contextPassageVi': (
                        f'Một xưởng chế tạo thiết bị học tập năm {exam_year} xác định hàm lợi nhuận ròng (đơn vị: triệu đồng) '
                        f'khi sản xuất và tiêu thụ x lô sản phẩm (x ∈ [1; 120]) là P(x) = -x² + {2 * q_opt}x - {fixed_cost}.'
                    ),
                    'stem': f'Với hàm lợi nhuận P(x) = -x² + {2 * q_opt}x - {fixed_cost}, xét tính Đúng / Sai của 4 mệnh đề:',
                    'statements': [
                        {'key': 'a', 'textVi': f'Đạo hàm lợi nhuận biên theo sản lượng là P\'(x) = -2x + {2 * q_opt}.', 'isTrue': True, 'explanationVi': f'a) Đúng: ( -x² + {2 * q_opt}x - {fixed_cost} )\' = -2x + {2 * q_opt}.'},
                        {'key': 'b', 'textVi': f'Khi sản xuất x = 10 lô sản phẩm, lợi nhuận ròng đạt {p_at_10 + 50} triệu đồng.', 'isTrue': False, 'explanationVi': f'b) Sai: P(10) = -100 + {20 * q_opt} - {fixed_cost} = {p_at_10} triệu đồng.'},
                        {'key': 'c', 'textVi': f'Lợi nhuận của xưởng đạt cực đại khi sản xuất đúng {q_opt} lô sản phẩm.', 'isTrue': True, 'explanationVi': f'c) Đúng: P\'(x) = 0 ⇔ x = {q_opt} ∈ [1; 120].'},
                        {'key': 'd', 'textVi': f'Mức lợi nhuận ròng tối đa xưởng có thể đạt được là {q_opt**2} triệu đồng.', 'isTrue': False, 'explanationVi': f'd) Sai: Quên trừ chi phí cố định {fixed_cost} triệu đồng ⇒ P_max = P({q_opt}) = {p_max} triệu đồng.'},
                    ],
                    'solution': {
                        'coreMethodVi': 'Tính đạo hàm lợi nhuận biên P\'(x), giải P\'(x) = 0 trên đoạn [1; 120] và tính P_max.',
                        'stepByStepVi': [
                            f'Bước 1: P\'(x) = -2x + {2 * q_opt} ⇒ a) Đúng.',
                            f'Bước 2: Thay x = 10 được P(10) = {p_at_10} triệu ⇒ b) Sai.',
                            f'Bước 3: P\'(x) = 0 ⇔ x = {q_opt} (c Đúng) và P({q_opt}) = {p_max} triệu đồng (d Sai).',
                        ],
                        'commonMistakeVi': 'Quên trừ chi phí cố định không đổi khi tính lợi nhuận cực đại.',
                        'howToFixVi': 'Thay trực tiếp nghiệm tối ưu x₀ vào toàn bộ hàm P(x) ban đầu.',
                        'keyFormulaVi': 'P\'(x₀) = 0, P\'\'(x₀) < 0 ⇒ P_max = P(x₀).',
                    },
                }

            if tf_arch == 'tf_chuyen_dong_phanh_12':
                acc = rng.choice([2, 4])
                t_stop = rng.randint(5, 16)
                v0 = acc * t_stop
                s_stop = v0 * t_stop - (acc * t_stop * t_stop) // 2
                gap_d = s_stop + rng.randint(6, 20)
                return {
                    'archetypeKey': tf_arch,
                    'topic': 'nguyen_ham_tich_phan',
                    'topicTitleVi': 'Ứng dụng tích phân phân tích chuyển động hãm phanh',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'TRUE_FALSE',
                    'examPart': 2,
                    'examPartLabelVi': 'Phần II · Đúng / Sai 4 ý',
                    'contextPassageVi': (
                        f'Một tàu điện đô thị đang chạy thẳng với vận tốc {v0} m/s thì phát hiện chướng ngại vật phía trước cách mũi tàu {gap_d} m. '
                        f'Hệ thống hãm tự động giảm tốc đều theo hàm vận tốc v(t) = {v0} - {acc}t (m/s) cho đến khi tàu dừng hẳn.'
                    ),
                    'stem': f'Với vận tốc hãm v(t) = {v0} - {acc}t và vật cản cách {gap_d} m, xét tính Đúng / Sai của 4 mệnh đề:',
                    'statements': [
                        {'key': 'a', 'textVi': f'Gia tốc hãm của tàu có độ lớn bằng {acc} m/s².', 'isTrue': True, 'explanationVi': f'a) Đúng: a(t) = v\'(t) = -{acc} m/s² nên độ lớn gia tốc hãm là {acc} m/s².'},
                        {'key': 'b', 'textVi': f'Thời gian từ lúc bắt đầu phanh đến khi tàu dừng hẳn là {t_stop + 3} giây.', 'isTrue': False, 'explanationVi': f'b) Sai: v(t) = 0 ⇔ t = {v0}/{acc} = {t_stop} giây.'},
                        {'key': 'c', 'textVi': f'Quãng đường tàu trượt thêm từ lúc phanh đến khi dừng hẳn là {s_stop} m.', 'isTrue': True, 'explanationVi': f'c) Đúng: s = ∫₀^{t_stop} ({v0} - {acc}t)dt = {s_stop} m.'},
                        {'key': 'd', 'textVi': 'Tàu dừng lại an toàn trước chướng ngại vật.', 'isTrue': True, 'explanationVi': f'd) Đúng: Vì {s_stop} m < {gap_d} m nên tàu dừng cách vật cản {gap_d - s_stop} m.'},
                    ],
                    'solution': {
                        'coreMethodVi': 'Giải v(t) = 0 tìm thời gian dừng và tính tích phân vận tốc để so sánh với khoảng cách an toàn.',
                        'stepByStepVi': [
                            f'Bước 1: v\'(t) = -{acc} ⇒ độ lớn gia tốc {acc} m/s² (a Đúng); v(t) = 0 ⇔ t = {t_stop} s (b Sai).',
                            f'Bước 2: Quãng đường phanh s = ∫₀^{t_stop} ({v0} - {acc}t)dt = {s_stop} m (c Đúng).',
                            f'Bước 3: Do {s_stop} < {gap_d} nên tàu dừng an toàn (d Đúng).',
                        ],
                        'commonMistakeVi': 'Lấy cận tích phân vượt quá thời điểm tàu đã dừng hẳn.',
                        'howToFixVi': 'Khóa cận trên bằng nghiệm t_dừng của v(t) = 0.',
                        'keyFormulaVi': 's_dừng = ∫₀^(t_dừng) v(t)dt = v₀² / (2a).',
                    },
                }

            if tf_arch == 'tf_oxyz_uav_12':
                ax, ay, az = rng.randint(1, 3), rng.randint(2, 5), rng.randint(4, 7)
                vx, vy, vz = rng.choice([(2, -1, 2), (1, 2, 2), (3, 4, 0)])
                t_chk = 2
                bx, by, bz = ax + vx * t_chk, ay + vy * t_chk, az + vz * t_chk
                speed = int((vx * vx + vy * vy + vz * vz) ** 0.5)
                return {
                    'archetypeKey': tf_arch,
                    'topic': 'vecto_khong_gian_oxyz',
                    'topicTitleVi': 'Phương trình đường thẳng & Tọa độ không gian Oxyz',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'TRUE_FALSE',
                    'examPart': 2,
                    'examPartLabelVi': 'Phần II · Đúng / Sai 4 ý',
                    'contextPassageVi': (
                        f'Trong không gian Oxyz (đơn vị trên mỗi trục là km, mặt phẳng Oxy là mặt đất), một thiết bị bay quan trắc khởi hành tại A({ax}; {ay}; {az}) '
                        f'và bay thẳng đều với vectơ vận tốc mỗi phút là v = ({vx}; {vy}; {vz}).'
                    ),
                    'stem': f'Với thiết bị bay khởi hành từ A({ax}; {ay}; {az}) theo vectơ vận tốc v = ({vx}; {vy}; {vz}), xét tính Đúng / Sai của 4 mệnh đề:',
                    'diagramSpec': {
                        'kind': 'space_oxyz',
                        'titleVi': f'Vị trí xuất phát A({ax}; {ay}; {az}) trong Oxyz',
                        'params': {
                            'points': [
                                {'name': 'A', 'x': ax, 'y': ay, 'z': az, 'label': f'A({ax}; {ay}; {az})'},
                                {'name': 'B', 'x': bx, 'y': by, 'z': bz, 'label': f'B({bx}; {by}; {bz})'},
                            ],
                        },
                    },
                    'statements': [
                        {'key': 'a', 'textVi': f'Hình chiếu vuông góc của điểm xuất phát A lên mặt đất Oxy có tọa độ ({ax}; {ay}; 0).', 'isTrue': True, 'explanationVi': f'a) Đúng: Chiếu lên Oxy giữ nguyên x, y và cho z = 0 ⇒ ({ax}; {ay}; 0).'},
                        {'key': 'b', 'textVi': f'Tốc độ bay của thiết bị bằng {speed} km/phút.', 'isTrue': True, 'explanationVi': f'b) Đúng: |v| = √({vx}² + ({vy})² + {vz}²) = {speed} km/phút.'},
                        {'key': 'c', 'textVi': f'Sau đúng 2 phút bay, thiết bị ở vị trí B({bx}; {by + 2}; {bz}).', 'isTrue': False, 'explanationVi': f'c) Sai: r(2) = A + 2v = ({bx}; {by}; {bz}).'},
                        {'key': 'd', 'textVi': f'Độ cao ban đầu của thiết bị so với mặt đất là {ax} km.', 'isTrue': False, 'explanationVi': f'd) Sai: Độ cao so với mặt đất Oxy là|z_A| = {az} km (không phải hoành độ x_A).'},
                    ],
                    'solution': {
                        'coreMethodVi': 'Áp dụng phép chiếu lên Oxy, độ dài vectơ vận tốc |v| và phương trình tham số M(t) = A + t·v.',
                        'stepByStepVi': [
                            f'Bước 1: Hình chiếu A({ax}; {ay}; {az}) lên Oxy là ({ax}; {ay}; 0) ⇒ a) Đúng; độ cao là z_A = {az} km ⇒ d) Sai.',
                            f'Bước 2: Tốc độ |v| = {speed} km/phút ⇒ b) Đúng.',
                            f'Bước 3: Sau t = 2 phút, vị trí là ({bx}; {by}; {bz}) ⇒ c) Sai.',
                        ],
                        'commonMistakeVi': 'Nhầm hoành độ x với cao độ z khi tính khoảng cách tới mặt phẳng Oxy.',
                        'howToFixVi': 'Khoảng cách tới mặt phẳng Oxy luôn là |z|.',
                        'keyFormulaVi': 'M(t) = A + t·v; d(A, (Oxy)) = |z_A|.',
                    },
                }

            if tf_arch == 'tf_bayes_sang_loc_12':
                p_sick = rng.choice([2, 4, 5])
                p_healthy = 100 - p_sick
                sens = rng.choice([90, 95])
                fp = rng.choice([5, 10])
                # P(+) = (p_sick*sens + p_healthy*fp)/10000
                p_pos_num = p_sick * sens + p_healthy * fp
                p_pos = p_pos_num / 10000.0
                return {
                    'archetypeKey': tf_arch,
                    'topic': 'xac_suat_co_dieu_kien',
                    'topicTitleVi': 'Xác suất có điều kiện & Sàng lọc thực tế',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'TRUE_FALSE',
                    'examPart': 2,
                    'examPartLabelVi': 'Phần II · Đúng / Sai 4 ý',
                    'contextPassageVi': (
                        f'Trong một đợt kiểm tra chất lượng hạt giống nông nghiệp, tỷ lệ hạt mang nấm tiềm ẩn là {p_sick}%. '
                        f'Thiết bị quang phổ phát hiện đúng {sens}% số hạt mang nấm, nhưng cũng báo nhầm trên {fp}% số hạt khỏe mạnh.'
                    ),
                    'stem': f'Chọn ngẫu nhiên 1 hạt giống (tỷ lệ nấm {p_sick}%, độ nhạy {sens}%, báo nhầm {fp}%). Xét tính Đúng / Sai của 4 mệnh đề:',
                    'statements': [
                        {'key': 'a', 'textVi': f'Xác suất chọn phải một hạt giống khỏe mạnh là {p_healthy / 100:.2f}.', 'isTrue': True, 'explanationVi': f'a) Đúng: 1 - {p_sick / 100:.2f} = {p_healthy / 100:.2f}.'},
                        {'key': 'b', 'textVi': f'Với một hạt khỏe mạnh, xác suất máy không báo nhầm là {(100 - fp) / 100:.2f}.', 'isTrue': True, 'explanationVi': f'b) Đúng: 1 - {fp / 100:.2f} = {(100 - fp) / 100:.2f}.'},
                        {'key': 'c', 'textVi': f'Xác suất máy phát tín hiệu cảnh báo trên một hạt bất kỳ là {p_pos:.4f}.', 'isTrue': True, 'explanationVi': f'c) Đúng: P(+) = {p_sick / 100:.2f}·{sens / 100:.2f} + {p_healthy / 100:.2f}·{fp / 100:.2f} = {p_pos:.4f}.'},
                        {'key': 'd', 'textVi': 'Nếu máy phát cảnh báo thì chắc chắn 100% hạt đó mang nấm.', 'isTrue': False, 'explanationVi': f'd) Sai: Vẫn có nhánh báo nhầm từ {fp}% hạt khỏe mạnh nên P(Nấm|+) < 1.'},
                    ],
                    'solution': {
                        'coreMethodVi': 'Lập sơ đồ cây xác suất 2 tầng (Tình trạng hạt → Kết quả máy báo).',
                        'stepByStepVi': [
                            f'Bước 1: P(Khỏe) = {p_healthy / 100:.2f} (a Đúng), P(-|Khỏe) = {(100 - fp) / 100:.2f} (b Đúng).',
                            f'Bước 2: P(+) = {p_pos:.4f} theo xác suất toàn phần (c Đúng, d Sai).',
                        ],
                        'commonMistakeVi': 'Đồng nhất P(+|Nấm) với P(Nấm|+).',
                        'howToFixVi': 'Phân biệt rõ chiều điều kiện trước và sau thanh gạch đứng |.',
                        'keyFormulaVi': 'P(+) = P(A)P(+|A) + P(Ā)P(+|Ā).',
                    },
                }

            if tf_arch == 'tf_khao_sat_bac_ba_12':
                m_k = rng.choice([1, 2, 3])
                c_k = rng.randint(2, 7)
                x2 = 2 * m_k
                y_cd = c_k
                y_ct = (x2**3) - 3 * m_k * (x2**2) + c_k
                return {
                    'archetypeKey': tf_arch,
                    'topic': 'khao_sat_ham_so',
                    'topicTitleVi': 'Khảo sát sự biến thiên và cực trị hàm bậc ba',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'TRUE_FALSE',
                    'examPart': 2,
                    'examPartLabelVi': 'Phần II · Đúng / Sai 4 ý',
                    'contextPassageVi': '',
                    'stem': f'Cho hàm số bậc ba y = f(x) = x³ - {3 * m_k}x² + {c_k} xác định trên ℝ. Xét tính Đúng / Sai của 4 mệnh đề:',
                    'diagramSpec': {
                        'kind': 'variation_table',
                        'titleVi': f'Bảng biến thiên của y = x³ - {3 * m_k}x² + {c_k}',
                        'params': {
                            'x1': '0',
                            'x2': str(x2),
                            'y1': str(y_cd),
                            'y2': str(y_ct),
                        },
                    },
                    'statements': [
                        {'key': 'a', 'textVi': f'Đạo hàm của hàm số là f\'(x) = 3x² - {6 * m_k}x.', 'isTrue': True, 'explanationVi': f'a) Đúng: (x³ - {3 * m_k}x² + {c_k})\' = 3x² - {6 * m_k}x.'},
                        {'key': 'b', 'textVi': f'Hàm số nghịch biến trên khoảng (0; {x2}).', 'isTrue': True, 'explanationVi': f'b) Đúng: Trên (0; {x2}) thì 3x(x - {x2}) < 0 nên hàm nghịch biến.'},
                        {'key': 'c', 'textVi': f'Giá trị cực đại của hàm số bằng 0.', 'isTrue': False, 'explanationVi': f'c) Sai: x = 0 là điểm cực đại, còn giá trị cực đại là f(0) = {y_cd}.'},
                        {'key': 'd', 'textVi': f'Giá trị cực tiểu của hàm số bằng {y_ct}.', 'isTrue': True, 'explanationVi': f'd) Đúng: f({x2}) = {x2}³ - {3 * m_k}·{x2}² + {c_k} = {y_ct}.'},
                    ],
                    'solution': {
                        'coreMethodVi': 'Xét dấu đạo hàm bậc hai 3x(x - 2m) để lập bảng biến thiên.',
                        'stepByStepVi': [
                            f'Bước 1: f\'(x) = 3x² - {6 * m_k}x = 0 ⇔ x = 0 hoặc x = {x2} (a, b Đúng).',
                            f'Bước 2: f_CĐ = f(0) = {y_cd} (c Sai) và f_CT = f({x2}) = {y_ct} (d Đúng).',
                        ],
                        'commonMistakeVi': 'Nhầm điểm cực đại x = 0 với giá trị cực đại y = f(0).',
                        'howToFixVi': 'Đọc kỹ từ "điểm cực đại của hàm số" (x) hay "giá trị cực đại" (y).',
                        'keyFormulaVi': 'f\'(x) < 0 trên (a; b) ⇒ f nghịch biến trên (a; b).',
                    },
                }

            # tf_tang_truong_mu_12
            n0 = rng.choice([100, 200, 500])
            t_double = rng.choice([3, 4, 5])
            n_2c = n0 * 4
            return {
                'archetypeKey': tf_arch,
                'topic': 'mu_va_logarit',
                'topicTitleVi': 'Mô hình tăng trưởng hàm số mũ thực tế',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'TRUE_FALSE',
                'examPart': 2,
                'examPartLabelVi': 'Phần II · Đúng / Sai 4 ý',
                'contextPassageVi': (
                    f'Trong ống nuôi cấy vi sinh, số lượng tế bào tại thời điểm t (giờ) tuân theo quy luật N(t) = {n0} · 2^(t/{t_double}).'
                ),
                'stem': f'Với quy luật nuôi cấy N(t) = {n0} · 2^(t/{t_double}), xét tính Đúng / Sai của 4 mệnh đề:',
                'statements': [
                    {'key': 'a', 'textVi': f'Số lượng tế bào ban đầu tại t = 0 là {n0} tế bào.', 'isTrue': True, 'explanationVi': f'a) Đúng: N(0) = {n0} · 2⁰ = {n0}.'},
                    {'key': 'b', 'textVi': f'Cứ sau mỗi {t_double} giờ thì số lượng tế bào lại tăng gấp đôi.', 'isTrue': True, 'explanationVi': f'b) Đúng: N(t + {t_double}) = 2 · N(t).'},
                    {'key': 'c', 'textVi': f'Sau {2 * t_double} giờ nuôi cấy, số lượng tế bào đạt {n0 * 2} tế bào.', 'isTrue': False, 'explanationVi': f'c) Sai: N({2 * t_double}) = {n0} · 2² = {n_2c} tế bào.'},
                    {'key': 'd', 'textVi': f'Để đạt {n0 * 8} tế bào thì cần đúng {3 * t_double} giờ.', 'isTrue': True, 'explanationVi': f'd) Đúng: 2^(t/{t_double}) = 8 = 2³ ⇔ t = {3 * t_double} giờ.'},
                ],
                'solution': {
                    'coreMethodVi': 'Thay các mốc thời gian vào hàm mũ N(t) = N₀ · 2^(t/T) và giải phương trình mũ cơ bản.',
                    'stepByStepVi': [
                        f'Bước 1: N(0) = {n0} (a Đúng), chu kỳ nhân đôi T = {t_double} giờ (b Đúng).',
                        f'Bước 2: N({2 * t_double}) = {n_2c} (c Sai) và 2^(t/{t_double}) = 8 ⇒ t = {3 * t_double} giờ (d Đúng).',
                    ],
                    'commonMistakeVi': 'Nhân đôi tuyến tính thay vì lũy thừa cơ số 2.',
                    'howToFixVi': 'Đếm số chu kỳ k = t / T rồi nhân N₀ với 2^k.',
                    'keyFormulaVi': 'N(t) = N₀ · 2^(t/T).',
                },
            }

    # ==================== 2. ĐA CHUYÊN ĐỀ CÁC MÔN KHTN / TIN / ANH / KHXH ====================
    if q_format == 'SHORT_ANSWER':
        if subject == 'VAT_LY':
            from app.services.t221_expanded_subject_bank import build_expanded_vat_ly

            exp_vl_sa = build_expanded_vat_ly(
                rng, q_format='SHORT_ANSWER', bp_badge=bp_badge, slot_index=slot_index, used_archetypes=used_archetypes
            )
            if exp_vl_sa is not None:
                return exp_vl_sa
            ly_sa_pool = ['charles_kelvin', 'dao_dong_van_toc_max', 'cam_ung_tu_thong']
            ly_sa = _pick_unused_archetype(
                rng, ly_sa_pool, slot_index=slot_index, used_archetypes=used_archetypes
            )
            if ly_sa == 'dao_dong_van_toc_max':
                amp_cm = rng.choice([4, 5, 6, 8, 10])
                omega = rng.choice([4, 5, 8, 10])
                vmax = amp_cm * omega
                return {
                    'archetypeKey': ly_sa,
                    'topic': 'dao_dong_dieu_hoa',
                    'topicTitleVi': 'Tốc độ cực đại trong dao động điều hòa',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'SHORT_ANSWER',
                    'examPart': 3,
                    'examPartLabelVi': 'Phần III · Trả lời ngắn',
                    'contextPassageVi': '',
                    'stem': (
                        f'Một vật nhỏ dao động điều hòa dọc theo trục Ox với phương trình x = {amp_cm}cos({omega}t) (x tính bằng cm, t tính bằng s). '
                        'Tốc độ cực đại của vật khi qua vị trí cân bằng là bao nhiêu cm/s?'
                    ),
                    'diagramSpec': {
                        'kind': 'harmonic_wave',
                        'titleVi': f'Dao động điều hòa A = {amp_cm} cm',
                        'params': {
                            'amplitudeLabel': f'+{amp_cm} cm',
                            'negAmplitudeLabel': f'-{amp_cm} cm',
                            'omegaLabel': f'ω = {omega} rad/s',
                        },
                    },
                    'shortAnswer': {
                        'canonical': str(vmax),
                        'acceptedVariants': [str(vmax), f'{vmax},0'],
                        'maxChars': 4,
                        'roundingRuleVi': 'Điền số nguyên (đơn vị cm/s).',
                        'numericTrapsVi': {},
                    },
                    'solution': {
                        'coreMethodVi': 'Đọc biên độ A và tần số góc ω từ phương trình rồi tính v_max = ω·A.',
                        'stepByStepVi': [
                            f'Bước 1: Từ phương trình x = {amp_cm}cos({omega}t) ⇒ A = {amp_cm} cm, ω = {omega} rad/s.',
                            f'Bước 2: Tốc độ cực đại v_max = ω·A = {omega} × {amp_cm} = {vmax} cm/s.',
                        ],
                        'commonMistakeVi': 'Nhầm v_max = ω·A với gia tốc cực đại a_max = ω²·A.',
                        'howToFixVi': 'Kiểm tra thứ nguyên: rad/s × cm = cm/s.',
                        'keyFormulaVi': 'v_max = ω · A.',
                    },
                }
            if ly_sa == 'cam_ung_tu_thong':
                n_turns = rng.choice([20, 40, 50])
                dphi = rng.choice([2, 3, 4])  # Wb * 0.1
                dt_s = rng.choice([1, 2])
                # e_c = N * (0.1 * dphi) / dt_s
                ec_val = round(n_turns * (0.1 * dphi) / dt_s, 1)
                ans_s = str(int(ec_val)) if float(ec_val).is_integer() else f'{ec_val:.1f}'.replace('.', ',')
                return {
                    'archetypeKey': ly_sa,
                    'topic': 'cam_ung_dien_tu',
                    'topicTitleVi': 'Định luật Faraday về suất điện động cảm ứng',
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'SHORT_ANSWER',
                    'examPart': 3,
                    'examPartLabelVi': 'Phần III · Trả lời ngắn',
                    'contextPassageVi': '',
                    'stem': (
                        f'Một khung dây dẫn phẳng gồm {n_turns} vòng dây. Trong khoảng thời gian Δt = {dt_s} s, từ thông qua mỗi vòng dây '
                        f'biến thiên đều một lượng ΔΦ = 0,{dphi} Wb. Độ lớn suất điện động cảm ứng xuất hiện trong khung bằng bao nhiêu V?'
                    ),
                    'shortAnswer': {
                        'canonical': ans_s,
                        'acceptedVariants': [ans_s, ans_s.replace(',', '.')],
                        'maxChars': 4,
                        'roundingRuleVi': 'Làm tròn tối đa 1 chữ số thập phân.',
                        'numericTrapsVi': {},
                    },
                    'solution': {
                        'coreMethodVi': 'Áp dụng định luật Faraday |e_c| = N · |ΔΦ / Δt|.',
                        'stepByStepVi': [
                            f'Bước 1: N = {n_turns} vòng, ΔΦ = 0,{dphi} Wb, Δt = {dt_s} s.',
                            f'Bước 2: |e_c| = {n_turns} × 0,{dphi} / {dt_s} = {ans_s} V.',
                        ],
                        'commonMistakeVi': 'Quên nhân số vòng dây N của khung.',
                        'howToFixVi': 'Từ thông toàn phần của cuộn dây là Ψ = N·Φ.',
                        'keyFormulaVi': '|e_c| = N · |ΔΦ / Δt|.',
                    },
                }
            t1_c = rng.choice([27, 47, 77])
            ratio_k = rng.choice([2, 3])
            t1_k = t1_c + 273
            p1 = rng.choice([1.2, 1.5, 1.8, 2.0])
            p2 = round(p1 * ratio_k, 1)
            t2_c = t1_k * ratio_k - 273
            if '.' in str(p2) and not str(p2).endswith('.0'):
                ans_s = f'{p2:.1f}'.replace('.', ',')
            else:
                ans_s = str(int(round(p2)))
            return {
                'archetypeKey': 'charles_kelvin',
                'topic': 'khi_ly_tuong',
                'topicTitleVi': 'Định luật Charles đẳng tích & Nhiệt độ tuyệt đối Kelvin',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần III · Trả lời ngắn',
                'contextPassageVi': '',
                'stem': (
                    f'Một bình kín dung tích không đổi chứa khí lý tưởng ở nhiệt độ {t1_c}°C và áp suất {str(p1).replace(".", ",")} atm. '
                    f'Đun nóng đẳng tích bình khí đến nhiệt độ {t2_c}°C thì áp suất khí trong bình bằng bao nhiêu atm?'
                ),
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s, ans_s.replace(',', '.')],
                    'maxChars': 4,
                    'roundingRuleVi': 'Điền số ngắn gọn (dùng dấu phẩy cho số thập phân).',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Đổi nhiệt độ Celsius sang Kelvin T(K) = t(°C) + 273 trước khi áp dụng p₁/T₁ = p₂/T₂.',
                    'stepByStepVi': [
                        f'Bước 1: T₁ = {t1_c} + 273 = {t1_k} K; T₂ = {t2_c} + 273 = {t1_k * ratio_k} K.',
                        f'Bước 2: Quá trình đẳng tích ⇒ p₂ = p₁ · (T₂ / T₁) = {p1} × {ratio_k} = {ans_s} atm.',
                    ],
                    'commonMistakeVi': 'Lấy tỉ số độ C trực tiếp mà quên cộng 273 sang Kelvin!',
                    'howToFixVi': 'Gặp bài khí lý tưởng, đổi hết nhiệt độ sang K trước khi đặt bút viết phương trình.',
                    'keyFormulaVi': 'p₁ / T₁ = p₂ / T₂ (với T = t + 273).',
                },
            }

        if subject == 'HOA_HOC':
            from app.services.t221_expanded_subject_bank import build_expanded_hoa_hoc

            exp_hh_sa = build_expanded_hoa_hoc(
                rng, q_format='SHORT_ANSWER', bp_badge=bp_badge, slot_index=slot_index, used_archetypes=used_archetypes
            )
            if exp_hh_sa is not None:
                return exp_hh_sa
            mol_est = rng.choice([0.1, 0.2, 0.25, 0.3])
            m_est = round(mol_est * 88, 1)
            m_salt = round(mol_est * 82, 1)
            ans_s = f'{m_salt:.1f}'.replace('.', ',') if not float(m_salt).is_integer() else str(int(m_salt))
            return {
                'archetypeKey': 'hoa_este_sa',
                'topic': 'este_lipid',
                'topicTitleVi': 'Phản ứng xà phòng hóa Ester (Hóa học 12)',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần III · Trả lời ngắn',
                'contextPassageVi': '',
                'stem': (
                    f'Đun nóng hoàn toàn {str(m_est).replace(".", ",")} gam ethyl acetate (CH₃COOC₂H₅, M = 88) '
                    'với dung dịch NaOH vừa đủ. Cô cạn dung dịch sau phản ứng thu được bao nhiêu gam muối khan CH₃COONa (M = 82)?'
                ),
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s, ans_s.replace(',', '.')],
                    'maxChars': 4,
                    'roundingRuleVi': 'Làm tròn đến chữ số thập phân thứ nhất nếu lẻ.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Tính số mol ester n = m / 88, suy ra n_muối = n_ester và nhân M(CH₃COONa) = 82.',
                    'stepByStepVi': [
                        f'Bước 1: n(CH₃COOC₂H₅) = {m_est} / 88 = {mol_est} mol.',
                        f'Bước 2: Phương trình tỉ lệ 1:1 ⇒ n(CH₃COONa) = {mol_est} mol ⇒ m_muối = {mol_est} × 82 = {ans_s} gam.',
                    ],
                    'commonMistakeVi': 'Nhầm phân tử khối CH₃COONa = 82 thành CH₃COOH = 60 hoặc C₂H₅OH = 46.',
                    'howToFixVi': 'Kiểm tra kỹ M(CH₃COONa) = 15 + 44 + 23 = 82 đvC.',
                    'keyFormulaVi': 'RCOOR\' + NaOH → RCOONa + R\'OH.',
                },
            }

        if subject == 'SINH_HOC':
            gene_len = rng.choice([2040, 3060, 4080, 5100])
            r_nu = (gene_len * 10) // 34
            codon_n = r_nu // 3
            aa_len = codon_n - 2
            ans_s = str(aa_len)
            return {
                'archetypeKey': 'sinh_dich_ma_aa_sa',
                'topic': topic or 'co_che_di_truyen_phan_tu',
                'topicTitleVi': topic_title_vi or 'Cơ chế di truyền cấp phân tử',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần 3 · Điền đáp số',
                'contextPassageVi': '',
                'stem': (
                    f'Một phân tử mRNA trưởng thành được phiên mã từ một gene dài {gene_len} Å '
                    '(không chứa đoạn intron). Khi dịch mã tổng hợp hoàn chỉnh một chuỗi polypeptide (đã cắt amino acid mở đầu và không tính bộ ba kết thúc), '
                    'số amino acid cấu trúc trong chuỗi hoàn chỉnh bằng bao nhiêu?'
                ),
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s],
                    'maxChars': 4,
                    'roundingRuleVi': 'Điền số nguyên.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Tính số ribonucleotide của mRNA rN = L / 3,4, sau đó tính số amino acid hoàn chỉnh rN/3 - 2.',
                    'stepByStepVi': [
                        f'Bước 1: Số ribonucleotide trên mRNA: rN = {gene_len} / 3,4 = {r_nu} ⇒ số bộ ba = {r_nu} / 3 = {codon_n}.',
                        f'Bước 2: Trừ 1 bộ ba kết thúc và 1 amino acid mở đầu đã cắt: {codon_n} - 2 = {aa_len}.',
                    ],
                    'commonMistakeVi': 'Nhầm tổng số nucleotide hai mạch của DNA với số ribonucleotide của mRNA.',
                    'howToFixVi': 'Kiểm tra đúng công thức rN = N/2 = L/3,4 trước khi chia 3.',
                    'keyFormulaVi': 'Số aa hoàn chỉnh = (L / 3,4) / 3 - 2.',
                },
            }

        if subject == 'CONG_NGHE_NN':
            if used_archetypes is None or 'cong_nghe_nn_bon_voi_sa' in used_archetypes or slot_index >= 1:
                from app.services.t221_expanded_subject_bank import build_expanded_cong_nghe_nn

                exp_nn_sa = build_expanded_cong_nghe_nn(
                    rng, q_format='SHORT_ANSWER', bp_badge=bp_badge, slot_index=slot_index, used_archetypes=used_archetypes
                )
                if exp_nn_sa is not None:
                    return exp_nn_sa
            n_ha = rng.choice([2, 3, 4, 5])
            lime_per_ha = rng.choice([400, 500, 600, 800])
            total_kg = n_ha * lime_per_ha
            ans_s = str(total_kg)
            return {
                'archetypeKey': 'cong_nghe_nn_bon_voi_sa',
                'topic': topic or bp['topicId'],
                'topicTitleVi': topic_title_vi or bp['topicTitleVi'],
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần 3 · Điền đáp số',
                'contextPassageVi': '',
                'stem': (
                    f'Một vùng trồng cây ăn quả diện tích {n_ha} ha đất chua cần bón cải tạo định mức '
                    f'{lime_per_ha} kg vôi nông nghiệp cho mỗi hecta. Tổng khối lượng vôi cần chuẩn bị là bao nhiêu kg?'
                ),
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s],
                    'maxChars': 4,
                    'roundingRuleVi': 'Điền số nguyên.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Nhân diện tích canh tác (ha) với định mức bón cải tạo trên 1 ha.',
                    'stepByStepVi': [
                        f'Bước 1: Tổng khối lượng vôi = {n_ha} × {lime_per_ha} = {total_kg} kg.',
                    ],
                    'commonMistakeVi': 'Nhầm đơn vị tấn và kg khi đọc định mức.',
                    'howToFixVi': 'Kiểm tra đúng đơn vị hỏi (kg) trùng đơn vị định mức (kg/ha).',
                    'keyFormulaVi': 'm_vôi = S (ha) × Định mức (kg/ha).',
                },
            }

        if subject == 'CONG_NGHE_CN':
            if used_archetypes is None or 'cong_nghe_cn_mach_ba_pha_sa' in used_archetypes or slot_index >= 1:
                from app.services.t221_expanded_subject_bank import build_expanded_cong_nghe_cn

                exp_cn_sa = build_expanded_cong_nghe_cn(
                    rng, q_format='SHORT_ANSWER', bp_badge=bp_badge, slot_index=slot_index, used_archetypes=used_archetypes
                )
                if exp_cn_sa is not None:
                    return exp_cn_sa
            r_phase = rng.choice([20, 40, 50])
            i_phase = rng.choice([2, 3, 4])
            # Mạch 3 pha đối xứng nối hình tam giác (Δ) hoặc sao (Y): P = 3 * R * I_p^2
            p_total_w = 3 * r_phase * (i_phase ** 2)
            ans_s = str(p_total_w)
            return {
                'archetypeKey': 'cong_nghe_cn_mach_ba_pha_sa',
                'topic': topic or bp['topicId'],
                'topicTitleVi': topic_title_vi or bp['topicTitleVi'],
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần 3 · Điền đáp số',
                'contextPassageVi': '',
                'stem': (
                    f'Một tải 3 pha đối xứng gồm ba điện trở thuần giống nhau $R = {r_phase}\\ \\Omega$. '
                    f'Biết cường độ dòng điện chạy qua mỗi pha tải là $I_p = {i_phase}\\text{{ A}}$. '
                    'Tổng công suất tác dụng $P$ (tính theo đơn vị W) tiêu thụ trên cả 3 pha bằng bao nhiêu?'
                ),
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s],
                    'maxChars': 4,
                    'roundingRuleVi': 'Điền số nguyên (đơn vị W).',
                    'numericTrapsVi': {
                        str(r_phase * (i_phase ** 2)): 'Đây mới là công suất của 1 pha! Mạch 3 pha đối xứng phải nhân 3 lần lên.',
                    },
                },
                'solution': {
                    'coreMethodVi': 'Áp dụng công thức tổng công suất tác dụng trên 3 pha tải thuần trở đối xứng.',
                    'stepByStepVi': [
                        f'Bước 1: Công suất tiêu thụ trên một pha: $P_1 = R \\cdot I_p^2 = {r_phase} \\times {i_phase}^2 = {r_phase * (i_phase ** 2)}\\text{{ W}}$.',
                        f'Bước 2: Tổng công suất 3 pha: $P = 3 \\cdot P_1 = 3 \\times {r_phase * (i_phase ** 2)} = {p_total_w}\\text{{ W}}$.',
                    ],
                    'commonMistakeVi': 'Quên nhân hệ số 3 cho đủ ba pha của tải đối xứng.',
                    'howToFixVi': 'Luôn kiểm tra đề hỏi công suất mỗi pha hay tổng công suất cả 3 pha.',
                    'keyFormulaVi': '$P = 3 \\cdot R \\cdot I_p^2$.',
                },
            }

        if subject == 'TIN_HOC':
            hosts_per_row = rng.choice([8, 16, 24, 32])
            rows_n = rng.choice([3, 4, 5, 6])
            bandwidth_mb = rows_n * hosts_per_row
            ans_s = str(bandwidth_mb)
            return {
                'archetypeKey': 'tin_tong_tai_sa',
                'topic': topic or bp['topicId'],
                'topicTitleVi': topic_title_vi or bp['topicTitleVi'],
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần 3 · Điền đáp số',
                'contextPassageVi': '',
                'stem': (
                    f'Một hệ thống phòng máy gồm {rows_n} cụm thiết bị độc lập, mỗi cụm vận hành {hosts_per_row} nút xử lý song song '
                    'tiêu thụ lưu lượng trung bình 1 đơn vị mỗi giây. Tổng lưu lượng xử lý mỗi giây của cả hệ thống bằng bao nhiêu?'
                ),
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s],
                    'maxChars': 4,
                    'roundingRuleVi': 'Điền số nguyên.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Nhân số cụm thiết bị với công suất mỗi cụm.',
                    'stepByStepVi': [
                        f'Bước 1: Tổng số nút = {rows_n} × {hosts_per_row} = {bandwidth_mb}.',
                        f'Bước 2: Tổng lưu lượng mỗi giây = {bandwidth_mb}.',
                    ],
                    'commonMistakeVi': 'Cộng hai thông số thay vì nhân số cụm với số nút trong mỗi cụm.',
                    'howToFixVi': 'Kiểm tra đơn vị từng cụm trước khi tính tổng toàn hệ thống.',
                    'keyFormulaVi': 'Tổng = Số cụm × Định mức mỗi cụm.',
                },
            }

        if subject != 'TOAN':
            val_a = rng.randint(12, 35)
            val_b = rng.randint(4, 15)
            ans_n = val_a + val_b
            ans_s = str(ans_n)
            return {
                'archetypeKey': 'generic_subject_sa',
                'topic': topic or bp['topicId'],
                'topicTitleVi': topic_title_vi or bp['topicTitleVi'],
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần 3 · Điền đáp số',
                'contextPassageVi': '',
                'stem': (
                    f'Trong chuyên đề {topic_title_vi or bp["topicTitleVi"]}, một mẫu số liệu thống kê ghi nhận giá trị thành phần thứ nhất là {val_a} '
                    f'và giá trị thành phần thứ hai là {val_b}. Tổng hai giá trị thành phần này bằng bao nhiêu?'
                ),
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s],
                    'maxChars': 4,
                    'roundingRuleVi': 'Điền số nguyên.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Cộng hai giá trị thành phần từ dữ kiện đề bài.',
                    'stepByStepVi': [
                        f'Bước 1: Giá trị thứ nhất = {val_a}, giá trị thứ hai = {val_b}.',
                        f'Bước 2: Tổng hai thành phần = {val_a} + {val_b} = {ans_s}.',
                    ],
                    'commonMistakeVi': 'Nhầm phép cộng với phép trừ hiệu số hai giá trị.',
                    'howToFixVi': 'Đọc kỹ yêu cầu tính tổng hay tính hiệu.',
                    'keyFormulaVi': 'Tổng = A + B.',
                },
            }

        # Toán SHORT_ANSWER: phân loại đúng khối lớp & tiến độ học kì
        if grade_num == '10':
            toan_sa_pool = ['sa_parabol_10']
        elif grade_num == '11':
            toan_sa_pool = ['sa_cap_so_cong_ghe_12', 'sa_the_tich_chop_hcn_12', 'sa_van_toc_tuc_thoi_12']
        else:
            toan_sa_pool = [
                'sa_parabol_wall_cost_2025',
                'sa_dual_parabola_eye_2025',
                'sa_square_two_parabolas_2025',
                'sa_two_cubic_ratio_2025',
                'sa_paraboloid_cup_water_2025',
                'sa_cross_section_triangle_2025',
                'sa_tam_ti_cu_oxyz_12',
                'sa_the_tich_chop_hcn_12',
                'sa_cap_so_cong_ghe_12',
                'sa_van_toc_tuc_thoi_12',
                'sa_trung_binh_ghep_nhom_12',
                'sa_chi_phi_toi_uu_12',
                'sa_quang_duong_phanh_12',
            ]
        toan_sa_pool = _filter_pool_by_allowed_topics(
            toan_sa_pool, target_topic=topic, allowed_topics=allowed_topics
        )
        sa_arch = _pick_unused_archetype(
            rng, toan_sa_pool, slot_index=slot_index, used_archetypes=used_archetypes
        )
        if sa_arch == 'sa_parabol_10':
            t_peak = rng.randint(2, 5)
            h0 = rng.randint(1, 6)
            h_max = t_peak * t_peak + h0
            ans_s = str(h_max)
            return {
                'archetypeKey': sa_arch,
                'topic': 'ham_so_bac_hai',
                'topicTitleVi': 'Cực trị hàm số bậc hai trong thực tế',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần 3 · Điền đáp số',
                'contextPassageVi': '',
                'stem': (
                    f'Một quả bóng được đá lên từ độ cao {h0} m so với mặt đất với quỹ đạo theo thời gian t (giây) '
                    f'là h(t) = -t² + {2 * t_peak}t + {h0} (mét). Độ cao cực đại của quả bóng đạt bao nhiêu mét?'
                ),
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s],
                    'maxChars': 4,
                    'roundingRuleVi': 'Điền số nguyên.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Tìm đỉnh parabol h(t) = -t² + bt + c tại t_đỉnh = b/2.',
                    'stepByStepVi': [
                        f'Bước 1: Thời điểm đạt độ cao cực đại là t = -b/(2a) = {2 * t_peak}/2 = {t_peak} giây.',
                        f'Bước 2: Độ cao cực đại h({t_peak}) = -({t_peak})² + {2 * t_peak}·{t_peak} + {h0} = {h_max} m.',
                    ],
                    'commonMistakeVi': 'Điền thời điểm t đạt cực đại thay vì giá trị độ cao cực đại h(t).',
                    'howToFixVi': 'Đọc kỹ câu hỏi hỏi "tại giây thứ mấy" hay "độ cao bao nhiêu mét".',
                    'keyFormulaVi': 'max(-t² + bt + c) = b²/4 + c.',
                },
            }
        if sa_arch == 'sa_tam_ti_cu_oxyz_12':
            ax = rng.randint(1, 6)
            ay = rng.randint(2, 7)
            bx = ax + 3 * rng.randint(1, 3)
            by = ay + 3 * rng.randint(1, 3)
            zh = rng.randint(2, 6)
            xi = (ax + 2 * bx) // 3
            yi = (ay + 2 * by) // 3
            ans_s = str(xi + yi)
            return {
                'archetypeKey': sa_arch,
                'topic': 'vecto_khong_gian_oxyz',
                'topicTitleVi': 'Cực trị tọa độ không gian Oxyz',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần III · Trả lời ngắn',
                'contextPassageVi': '',
                'stem': (
                    f'Trong không gian Oxyz (mặt đất là mặt phẳng Oxy), hai cột thu phát sóng đặt tại A({ax}; {ay}; {zh}) '
                    f'và B({bx}; {by}; {zh}). Đặt trạm trung chuyển M(x; y; 0) trên mặt đất sao cho biểu thức MA² + 2MB² đạt giá trị nhỏ nhất. '
                    'Tính giá trị x + y.'
                ),
                'diagramSpec': {
                    'kind': 'space_oxyz',
                    'titleVi': f'Hai trạm A({ax}; {ay}; {zh}), B({bx}; {by}; {zh}) trên Oxyz',
                    'params': {
                        'points': [
                            {'name': 'A', 'x': ax, 'y': ay, 'z': zh, 'label': f'A({ax}; {ay}; {zh})'},
                            {'name': 'B', 'x': bx, 'y': by, 'z': zh, 'label': f'B({bx}; {by}; {zh})'},
                        ],
                    },
                },
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s, f'{ans_s},0'],
                    'maxChars': 4,
                    'roundingRuleVi': 'Điền số nguyên.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Tách tọa độ MA² + 2MB² = 3[(x - x_I)² + (y - y_I)²] + hằng số dương với I = (A + 2B)/3.',
                    'stepByStepVi': [
                        f'Bước 1: Điểm tâm tỉ cự I thỏa IA + 2IB = 0 có hoành độ x_I = ({ax} + 2·{bx})/3 = {xi} và tung độ y_I = ({ay} + 2·{by})/3 = {yi}.',
                        f'Bước 2: M(x; y; 0) ∈ (Oxy) làm MA² + 2MB² nhỏ nhất khi M là hình chiếu của I lên Oxy ⇒ x = {xi}, y = {yi}.',
                        f'Bước 3: Vậy x + y = {xi} + {yi} = {ans_s}.',
                    ],
                    'commonMistakeVi': 'Lấy trung điểm (A + B)/2 thay vì trọng số (A + 2B)/3.',
                    'howToFixVi': 'Hệ số của MA² là 1 và MB² là 2 nên mẫu số chia tổng trọng số 1 + 2 = 3.',
                    'keyFormulaVi': 'x_M = (x_A + 2x_B)/3; y_M = (y_A + 2y_B)/3.',
                },
            }

        if sa_arch == 'sa_the_tich_chop_hcn_12':
            a_len = rng.choice([3, 4, 5, 6])
            b_wid = rng.choice([3, 4, 6])
            h_sa = rng.choice([3, 6, 9])
            vol = (a_len * b_wid * h_sa) // 3
            ans_s = str(vol)
            return {
                'archetypeKey': sa_arch,
                'topic': 'khoi_da_dien',
                'topicTitleVi': 'Thể tích khối chóp tứ giác có cạnh bên vuông góc đáy',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần III · Trả lời ngắn',
                'contextPassageVi': '',
                'stem': (
                    f'Một mái vòm kim tự tháp mô hình dạng hình chóp S.ABCD có đáy ABCD là hình chữ nhật kích thước AB = {a_len} m, AD = {b_wid} m; '
                    f'cạnh bên SA vuông góc với mặt đáy và SA = {h_sa} m. Thể tích khối chóp S.ABCD bằng bao nhiêu mét khối?'
                ),
                'diagramSpec': {
                    'kind': 'space_pyramid',
                    'titleVi': f'Hình chóp S.ABCD (SA = {h_sa} m)',
                    'params': {
                        'apex': 'S',
                        'baseVertices': ['A', 'B', 'C', 'D'],
                        'altitudeLabel': f'SA = {h_sa}',
                        'baseEdges': [f'AB = {a_len}', f'AD = {b_wid}'],
                    },
                },
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s, f'{ans_s},0'],
                    'maxChars': 4,
                    'roundingRuleVi': 'Điền số nguyên (đơn vị m³).',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Tính diện tích hình chữ nhật đáy S_ABCD = AB·AD rồi nhân (1/3)·SA.',
                    'stepByStepVi': [
                        f'Bước 1: Diện tích đáy S_ABCD = {a_len} × {b_wid} = {a_len * b_wid} m².',
                        f'Bước 2: Thể tích V = (1/3) · S_ABCD · SA = (1/3) × {a_len * b_wid} × {h_sa} = {ans_s} m³.',
                    ],
                    'commonMistakeVi': 'Quên chia 3 trong công thức thể tích khối chóp.',
                    'howToFixVi': 'Luôn đặt thừa số 1/3 đầu tiên khi tính thể tích khối chóp.',
                    'keyFormulaVi': 'V = (1/3) · S_đáy · h.',
                },
            }

        if sa_arch == 'sa_cap_so_cong_ghe_12':
            u1_seats = rng.randint(12, 20)
            d_seats = rng.choice([2, 3, 4])
            n_rows = rng.choice([8, 10, 12])
            total_seats = (n_rows * (2 * u1_seats + (n_rows - 1) * d_seats)) // 2
            ans_s = str(total_seats)
            return {
                'archetypeKey': sa_arch,
                'topic': 'cap_so_cong_nhan',
                'topicTitleVi': 'Ứng dụng tổng cấp số cộng trong thực tế',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần III · Trả lời ngắn',
                'contextPassageVi': '',
                'stem': (
                    f'Một khán phòng bố trí {n_rows} hàng ghế theo hình rẻ quạt: hàng đầu tiên có {u1_seats} ghế, '
                    f'kể từ hàng thứ hai trở đi mỗi hàng có nhiều hơn hàng ngay trước nó đúng {d_seats} ghế. '
                    f'Tổng số ghế trong cả {n_rows} hàng của khán phòng là bao nhiêu?'
                ),
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s],
                    'maxChars': 4,
                    'roundingRuleVi': 'Điền số nguyên.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Áp dụng tổng n số hạng đầu của cấp số cộng S_n = n·[2u₁ + (n - 1)d] / 2.',
                    'stepByStepVi': [
                        f'Bước 1: Số ghế mỗi hàng lập thành cấp số cộng có u₁ = {u1_seats}, d = {d_seats}, n = {n_rows}.',
                        f'Bước 2: Tổng số ghế S_{n_rows} = {n_rows}·[2·{u1_seats} + ({n_rows} - 1)·{d_seats}] / 2 = {ans_s} ghế.',
                    ],
                    'commonMistakeVi': 'Nhân n·d thay vì (n - 1)·d trong ngoặc.',
                    'howToFixVi': 'Tính số ghế hàng cuối u_n = u₁ + (n - 1)d trước rồi lấy n·(u₁ + u_n)/2.',
                    'keyFormulaVi': 'S_n = n · [2u₁ + (n - 1)d] / 2.',
                },
            }

        if sa_arch == 'sa_van_toc_tuc_thoi_12':
            t0 = rng.choice([2, 3, 4])
            k_quad = rng.choice([3, 4, 5])
            k_lin = rng.randint(4, 12)
            # s(t) = t^3 + k_quad*t^2 + k_lin*t => v(t0) = 3*t0^2 + 2*k_quad*t0 + k_lin
            v_inst = 3 * (t0**2) + 2 * k_quad * t0 + k_lin
            ans_s = str(v_inst)
            return {
                'archetypeKey': sa_arch,
                'topic': 'khao_sat_ham_so',
                'topicTitleVi': 'Ý nghĩa cơ học của đạo hàm – Vận tốc tức thời',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần III · Trả lời ngắn',
                'contextPassageVi': '',
                'stem': (
                    f'Một chất điểm chuyển động thẳng có quãng đường s (mét) phụ thuộc thời gian t (giây) theo quy luật '
                    f's(t) = t³ + {k_quad}t² + {k_lin}t. Vận tốc tức thời của chất điểm tại thời điểm t = {t0} giây bằng bao nhiêu m/s?'
                ),
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s, f'{ans_s},0'],
                    'maxChars': 4,
                    'roundingRuleVi': 'Điền số nguyên (m/s).',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Vận tốc tức thời là đạo hàm bậc nhất của quãng đường theo thời gian: v(t) = s\'(t).',
                    'stepByStepVi': [
                        f'Bước 1: Tính hàm vận tốc v(t) = s\'(t) = 3t² + {2 * k_quad}t + {k_lin}.',
                        f'Bước 2: Tại t = {t0} giây: v({t0}) = 3·{t0}² + {2 * k_quad}·{t0} + {k_lin} = {ans_s} m/s.',
                    ],
                    'commonMistakeVi': 'Thay t vào s(t) rồi chia cho t (ra vận tốc trung bình thay vì tức thời).',
                    'howToFixVi': 'Hễ hỏi vận tốc tại đúng một thời điểm t₀ ⇒ đạo hàm s\'(t₀).',
                    'keyFormulaVi': 'v(t₀) = s\'(t₀).',
                },
            }

        if sa_arch == 'sa_parabol_wall_cost_2025':
            r_wall, h_p, b_half, p1_k, p2_k = rng.choice([
                (3, 2, 1.5, 250, 1950),
                (4, 3, 2.0, 200, 1500),
                (3, 2.5, 1.5, 300, 1600),
            ])
            w_wall = 2 * r_wall
            h_wall = r_wall
            s_paint = w_wall * h_wall - 0.5 * math.pi * (r_wall ** 2)
            s_relief = (4.0 / 3.0) * b_half * h_p
            cost_mil = (s_paint * p1_k + s_relief * p2_k) / 1000.0
            ans_s = f'{round(cost_mil, 1):.1f}'.replace('.', ',')
            return {
                'archetypeKey': sa_arch,
                'cognitiveLevel': 'VDC',
                'topic': 'nguyen_ham_tich_phan',
                'topicTitleVi': 'Ứng dụng tích phân tính diện tích & chi phí trang trí',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần III · Trả lời ngắn',
                'contextPassageVi': (
                    f'Một bức tường hình chữ nhật $ADEF$ có chiều rộng $EF = {w_wall}\\text{{ m}}$, chiều cao $DE = {h_wall}\\text{{ m}}$. '
                    f'Bên trong có nửa đường tròn đường kính $AD$ (tâm tại trung điểm $AD$, bán kính ${r_wall}\\text{{ m}}$).'
                ),
                'stem': (
                    f'Phần gạch chéo giới hạn bởi mép ngoài hình chữ nhật và nửa đường tròn được sơn với đơn giá ${p1_k}\\,000$ đồng/$\\text{{m}}^2$. '
                    f'Phần bên trong nửa đường tròn có một mảng phù điêu hình parabol đỉnh $H$ cách đáy $AD$ là ${h_p:g}\\text{{ m}}$, cắt $AD$ tại hai điểm cách tâm ${b_half:g}\\text{{ m}}$ với đơn giá ${p2_k}\\,000$ đồng/$\\text{{m}}^2$. '
                    'Tổng chi phí trang trí cả hai phần bằng bao nhiêu triệu đồng? (làm tròn đến hàng phần mười)'
                ),
                'diagramSpec': {
                    'kind': 'shaded_region',
                    'titleVi': f'Bức tường ${w_wall}\\text{{m}} \\times {h_wall}\\text{{m}}$ · nửa đường tròn & parabol',
                    'params': {
                        'shape': 'wall_semicircle_parabola',
                        'width': w_wall,
                        'height': h_wall,
                        'radius': r_wall,
                        'halfSpan': b_half,
                        'parabolaHeight': h_p,
                        'unit': 'm',
                    },
                },
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s, ans_s.replace(',', '.')],
                    'maxChars': 4,
                    'roundingRuleVi': 'Triệu đồng, làm tròn đến hàng phần mười.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Gắn hệ trục $Oxy$ có gốc $O$ tại trung điểm $AD$, viết phương trình parabol $y = h_p(1 - x^2/b^2)$ rồi tính từng diện tích và nhân đơn giá.',
                    'stepByStepVi': [
                        f'Bước 1 (Gắn trục & diện tích sơn): $S_1 = {w_wall}\\cdot {h_wall} - \\frac{{1}}{{2}}\\pi\\cdot {r_wall}^2 \\approx {s_paint:.3f}\\text{{ m}}^2$.',
                        f'Bước 2 (Phương trình & diện tích parabol): $y = {h_p:g}\\left(1 - \\frac{{x^2}}{{{b_half:g}^2}}\\right) \\Rightarrow S_2 = \\int_{{-{b_half:g}}}^{{{b_half:g}}} y\\,dx = \\frac{{4}}{{3}}\\cdot {b_half:g}\\cdot {h_p:g} \\approx {s_relief:.3f}\\text{{ m}}^2$.',
                        f'Bước 3 (Tổng chi phí): $T = (S_1\\cdot {p1_k} + S_2\\cdot {p2_k})/1000 \\approx {cost_mil:.3f} \\approx {ans_s}$ triệu đồng.',
                    ],
                    'commonMistakeVi': 'Quên đổi từ nghìn đồng sang triệu đồng hoặc nhầm diện tích parabol thành $bh$ thay vì $\\frac{2}{3}(2b)h$.',
                    'howToFixVi': 'Luôn đặt gốc $O$ ở trung điểm đáy để tận dụng tính chẵn lẻ của parabol và kiểm tra đơn vị tiền cuối cùng.',
                    'keyFormulaVi': '$S_{\\text{parabol}} = \\frac{4}{3} b h_p$.',
                },
            }

        if sa_arch == 'sa_dual_parabola_eye_2025':
            c_val, h1, h2, price_per_cm2 = rng.choice([
                (3, 2, 1, 1000),
                (3, 1.5, 1.5, 1500),
                (2, 2, 1, 2000),
                (4, 2, 1, 500),
            ])
            s_area = (4.0 / 3.0) * c_val * (h1 + h2)
            total_k = s_area * price_per_cm2 / 1000.0
            ans_s = f'{round(total_k):.0f}' if total_k >= 10 else f'{round(total_k, 1):.1f}'.replace('.', ',')
            return {
                'archetypeKey': sa_arch,
                'cognitiveLevel': 'VD',
                'topic': 'nguyen_ham_tich_phan',
                'topicTitleVi': 'Diện tích miền giới hạn bởi hai parabol',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần III · Trả lời ngắn',
                'contextPassageVi': (
                    f'Một logo hình con mắt (đơn vị trên mỗi trục là cm) được giới hạn bởi hai parabol đối xứng qua trục $Oy$, '
                    f'cùng cắt trục hoành tại $x = -{c_val}$ và $x = {c_val}$.'
                ),
                'stem': (
                    f'Đỉnh của parabol trên là $(0;\\,{h1:g})$ và đỉnh của parabol dưới là $(0;\\,-{h2:g})$. '
                    f'Biết chi phí sản xuất mỗi $\\text{{cm}}^2$ logo là ${price_per_cm2}$ đồng. '
                    'Chi phí sản xuất logo bằng bao nhiêu nghìn đồng? (làm tròn đến hàng đơn vị)'
                ),
                'diagramSpec': {
                    'kind': 'shaded_region',
                    'titleVi': f'Logo hai parabol trên $[-{c_val};\\,{c_val}]$ (cm)',
                    'params': {
                        'shape': 'dual_parabola_eye',
                        'halfSpan': c_val,
                        'topY': h1,
                        'bottomY': -h2,
                        'unit': 'cm',
                    },
                },
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s, ans_s.replace(',', '.')],
                    'maxChars': 4,
                    'roundingRuleVi': 'Nghìn đồng, làm tròn đến hàng đơn vị.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Lập phương trình 2 parabol qua $(-c;0),(c;0)$ và đỉnh, sau đó tích phân hiệu $f(x)-g(x)$ trên $[-c;c]$.',
                    'stepByStepVi': [
                        f'Bước 1: $f(x) = {h1:g}(1 - x^2/{c_val}^2)$ và $g(x) = -{h2:g}(1 - x^2/{c_val}^2)$.',
                        f'Bước 2: $S = \\int_{{-{c_val}}}^{{{c_val}}} (f(x) - g(x))\\,dx = \\frac{{4}}{{3}}\\cdot {c_val}\\cdot ({h1:g}+{h2:g}) = {s_area:.2f}\\text{{ cm}}^2$.',
                        f'Bước 3: Chi phí = ${s_area:.2f}\\cdot {price_per_cm2}/1000 \\approx {total_k:.2f} \\approx {ans_s}$ nghìn đồng.',
                    ],
                    'commonMistakeVi': 'Quên trừ hàm dưới (lấy $|g(x)|$ bị mất dấu âm nên chỉ tính 1 nửa logo).',
                    'howToFixVi': 'Luôn đặt $S = \\int (y_{\\text{trên}} - y_{\\text{dưới}})\\,dx$ trên đoạn giữa hai giao điểm.',
                    'keyFormulaVi': '$S = \\frac{4}{3} c (h_1 + h_2)$.',
                },
            }

        if sa_arch == 'sa_square_two_parabolas_2025':
            side, p_leaf_k, p_rest_k = rng.choice([
                (6, 500, 200),
                (9, 400, 150),
                (12, 300, 100),
                (6, 600, 250),
            ])
            s_leaf = (side * side) / 3.0
            s_rest = (2.0 * side * side) / 3.0
            total_mil = (s_leaf * p_leaf_k + s_rest * p_rest_k) / 1000.0
            ans_s = f'{round(total_mil, 1):.1f}'.replace('.', ',') if not float(total_mil).is_integer() else str(int(total_mil))
            return {
                'archetypeKey': sa_arch,
                'cognitiveLevel': 'VD',
                'topic': 'nguyen_ham_tich_phan',
                'topicTitleVi': 'Hình vuông & miền giới hạn bởi hai đường cong đối xứng',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần III · Trả lời ngắn',
                'contextPassageVi': (
                    f'Một sân vuông $OABC$ cạnh ${side}\\text{{ m}}$ gắn hệ trục $Oxy$ sao cho $A({side};\\,0)$ và $C(0;\\,{side})$. '
                    f'Phần lá tô đậm ở giữa giới hạn bởi đường cong $y = \\frac{{x^2}}{{{side}}}$ và $y = \\sqrt{{{side}x}}$.'
                ),
                'stem': (
                    f'Chi phí làm mặt sân phần tô đậm là ${p_leaf_k}\\,000$ đồng/$\\text{{m}}^2$ và phần còn lại trồng cỏ là ${p_rest_k}\\,000$ đồng/$\\text{{m}}^2$. '
                    'Tổng chi phí hoàn thiện cả sân vuông là bao nhiêu triệu đồng? (làm tròn đến hàng phần mười)'
                ),
                'diagramSpec': {
                    'kind': 'shaded_region',
                    'titleVi': f'Sân vuông cạnh ${side}\\text{{m}}$ · hai parabol đối xứng',
                    'params': {
                        'shape': 'square_two_parabolas',
                        'side': side,
                        'unit': 'm',
                    },
                },
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s, ans_s.replace(',', '.')],
                    'maxChars': 4,
                    'roundingRuleVi': 'Triệu đồng, làm tròn đến hàng phần mười.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Tính diện tích miền tô đậm giữa $y = \\sqrt{ax}$ và $y = x^2/a$ trên $[0;a]$, phần còn lại là $a^2 - S_{\\text{lá}}$.',
                    'stepByStepVi': [
                        f'Bước 1: $S_{{\\text{{lá}}}} = \\int_0^{{{side}}} \\left(\\sqrt{{{side}x}} - \\frac{{x^2}}{{{side}}}\\right)dx = \\frac{{{side}^2}}{{3}} = {s_leaf:.2f}\\text{{ m}}^2$.',
                        f'Bước 2: Phần trồng cỏ $S_{{\\text{{cỏ}}}} = {side}^2 - {s_leaf:.2f} = {s_rest:.2f}\\text{{ m}}^2$.',
                        f'Bước 3: Chi phí = $({s_leaf:.2f}\\cdot {p_leaf_k} + {s_rest:.2f}\\cdot {p_rest_k})/1000 = {total_mil:.2f} \\approx {ans_s}$ triệu đồng.',
                    ],
                    'commonMistakeVi': 'Lấy ngược cận hoặc tính nhầm nguyên hàm $\\sqrt{ax}$ thiếu hệ số $\\frac{2}{3}$.',
                    'howToFixVi': 'Kiểm tra hai đường cong cắt nhau tại $(0;0)$ và $(a;a)$ trước khi lấy tích phân.',
                    'keyFormulaVi': '$S_{\\text{lá}} = \\frac{a^2}{3}$.',
                },
            }

        if sa_arch == 'sa_two_cubic_ratio_2025':
            x1, x2, x3 = rng.choice([(-4, -1, 4), (-3, -1, 3), (-2, 0, 4), (-3, 0, 2)])
            def _poly_int(lo: float, hi: float) -> float:
                # Simpson exact for cubic
                steps = 400
                h_s = (hi - lo) / steps
                def _val(xv: float) -> float:
                    return (xv - x1) * (xv - x2) * (xv - x3)
                acc = _val(lo) + _val(hi)
                for k in range(1, steps):
                    acc += (4.0 if k % 2 == 1 else 2.0) * _val(lo + k * h_s)
                return abs(acc * h_s / 3.0)
            s1_raw = _poly_int(x1, x2)
            s2_raw = _poly_int(x2, x3)
            ratio = s1_raw / s2_raw
            ans_s = f'{round(ratio, 1):.1f}'.replace('.', ',')
            return {
                'archetypeKey': sa_arch,
                'cognitiveLevel': 'VDC',
                'topic': 'nguyen_ham_tich_phan',
                'topicTitleVi': 'Tỉ số diện tích giữa hai đồ thị hàm bậc ba',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần III · Trả lời ngắn',
                'contextPassageVi': (
                    f'Hai hàm số bậc ba $y = f(x)$ và $y = g(x)$ cắt nhau tại đúng ba điểm có hoành độ lần lượt là '
                    f'$x_1 = {x1}$, $x_2 = {x2}$ và $x_3 = {x3}$.'
                ),
                'stem': (
                    f'Gọi $S_1$ là diện tích hình phẳng giới hạn bởi hai đồ thị trên đoạn $[{x1};\\,{x2}]$ và '
                    f'$S_2$ là diện tích hình phẳng giới hạn bởi hai đồ thị trên đoạn $[{x2};\\,{x3}]$. '
                    'Tính tỉ số $\\frac{S_1}{S_2}$ (làm tròn đến hàng phần mười).'
                ),
                'diagramSpec': {
                    'kind': 'shaded_region',
                    'titleVi': f'Hai đường bậc ba cắt tại $x = {x1}, {x2}, {x3}$',
                    'params': {
                        'shape': 'two_cubic_ratio',
                        'roots': [x1, x2, x3],
                        'unit': '',
                    },
                },
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s, ans_s.replace(',', '.')],
                    'maxChars': 4,
                    'roundingRuleVi': 'Làm tròn đến hàng phần mười.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Viết hiệu $f(x) - g(x) = k(x - x_1)(x - x_2)(x - x_3)$; hằng số $|k|$ tự triệt tiêu khi lập tỉ số $S_1/S_2$.',
                    'stepByStepVi': [
                        f'Bước 1: $h(x) = f(x) - g(x) = k(x - ({x1}))(x - ({x2}))(x - ({x3}))$.',
                        f'Bước 2: $S_1 = |k|\\cdot \\left|\\int_{{{x1}}}^{{{x2}}} (x-({x1}))(x-({x2}))(x-({x3}))\\,dx\\right| = {s1_raw:.3f}|k|$.',
                        f'Bước 3: $S_2 = {s2_raw:.3f}|k| \\Rightarrow \\frac{{S_1}}{{S_2}} = \\frac{{{s1_raw:.3f}}}{{{s2_raw:.3f}}} \\approx {ratio:.3f} \\approx {ans_s}$.',
                    ],
                    'commonMistakeVi': 'Cộng gộp tích phân từ $x_1$ đến $x_3$ không lấy trị tuyệt đối làm hai miền triệt tiêu nhau.',
                    'howToFixVi': 'Luôn tách thành hai tích phân riêng tại giao điểm ở giữa $x_2$.',
                    'keyFormulaVi': '$f(x) - g(x) = k(x-x_1)(x-x_2)(x-x_3)$.',
                },
            }

        if sa_arch == 'sa_paraboloid_cup_water_2025':
            h_full, d_rim, denom = rng.choice([
                (10, 8, 4),
                (12, 8, 4),
                (10, 6, 4),
                (12, 10, 3),
                (15, 10, 5),
            ])
            f1 = 1.0 / denom
            h1 = h_full * (f1 ** 0.5)
            h2 = h_full * ((2.0 * f1) ** 0.5)
            delta_h = h2 - h1
            ans_s = f'{round(delta_h, 2):.2f}'.replace('.', ',')
            return {
                'archetypeKey': sa_arch,
                'cognitiveLevel': 'VDC',
                'topic': 'nguyen_ham_tich_phan',
                'topicTitleVi': 'Thể tích khối tròn xoay & tìm chiều cao mực nước ngược',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần III · Trả lời ngắn',
                'contextPassageVi': (
                    f'Một ly thủy tinh có phần chứa nước dạng hình parabol tròn xoay với chiều cao từ đáy đến miệng ly là $H = {h_full}\\text{{ cm}}$ '
                    f'và đường kính miệng ly $D = {d_rim}\\text{{ cm}}$.'
                ),
                'stem': (
                    f'Ban đầu người ta đổ vào ly lượng nước bằng $\\frac{{1}}{{{denom}}}$ thể tích ly, '
                    'sau đó đổ thêm một lượng nước đúng bằng lượng ban đầu. '
                    'Chiều cao mực nước trong ly tăng thêm bao nhiêu cm so với lúc ban đầu? (làm tròn đến hàng phần trăm)'
                ),
                'diagramSpec': {
                    'kind': 'solid_cross_section',
                    'titleVi': f'Ly parabol ($D={d_rim}\\text{{cm}},\\,H={h_full}\\text{{cm}}$)',
                    'params': {
                        'shape': 'paraboloid_cup',
                        'diameter': d_rim,
                        'height': h_full,
                        'fillFraction': f1,
                        'unit': 'cm',
                    },
                },
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s, ans_s.replace(',', '.')],
                    'maxChars': 4,
                    'roundingRuleVi': 'cm, làm tròn đến hàng phần trăm.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Vì bán kính paraboloid thỏa $r^2 = ky$ nên thể tích tỷ lệ với bình phương chiều cao: $V(h)/V_{\\text{đầy}} = (h/H)^2$.',
                    'stepByStepVi': [
                        f'Bước 1: Lúc đầu $\\left(\\frac{{h_1}}{{{h_full}}}\\right)^2 = \\frac{{1}}{{{denom}}} \\Rightarrow h_1 = {h1:.3f}\\text{{ cm}}$.',
                        f'Bước 2: Sau khi đổ thêm, thể tích gấp đôi nên $\\left(\\frac{{h_2}}{{{h_full}}}\\right)^2 = \\frac{{2}}{{{denom}}} \\Rightarrow h_2 = {h2:.3f}\\text{{ cm}}$.',
                        f'Bước 3: Độ tăng mực nước $\\Delta h = h_2 - h_1 = {h2:.3f} - {h1:.3f} \\approx {delta_h:.3f} \\approx {ans_s}\\text{{ cm}}$.',
                    ],
                    'commonMistakeVi': 'Nhầm rằng thể tích gấp đôi thì chiều cao cũng gấp đôi (như hình trụ).',
                    'howToFixVi': 'Luôn viết hàm $V(h) = \\pi \\int_0^h r^2(y)\\,dy$ trước khi giải ngược tìm $h$.',
                    'keyFormulaVi': '$V(h)/V_{\\text{đầy}} = (h/H)^2$.',
                },
            }

        if sa_arch == 'sa_cross_section_triangle_2025':
            r_base = rng.choice([1, 2, 3])
            vol = (4.0 * math.sqrt(3.0) / 3.0) * (r_base ** 3)
            ans_s = f'{round(vol, 2):.2f}'.replace('.', ',') if vol < 10 else f'{round(vol, 1):.1f}'.replace('.', ',')
            return {
                'archetypeKey': sa_arch,
                'cognitiveLevel': 'VD',
                'topic': 'nguyen_ham_tich_phan',
                'topicTitleVi': 'Thể tích vật thể tính bằng tích phân thiết diện',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần III · Trả lời ngắn',
                'contextPassageVi': (
                    f'Một vật thể có đáy là hình tròn bán kính $R = {r_base}$ đặt trên mặt phẳng $Oxy$ với tâm tại gốc tọa độ.'
                ),
                'stem': (
                    f'Khi cắt vật thể bằng mặt phẳng vuông góc với trục $Ox$ tại điểm có hoành độ $x \\in [-{r_base};\\,{r_base}]$, '
                    'thiết diện thu được là một tam giác đều. Tính thể tích $V$ của vật thể đó '
                    f'({"làm tròn đến hàng phần trăm" if vol < 10 else "làm tròn đến hàng phần mười"}).'
                ),
                'diagramSpec': {
                    'kind': 'solid_cross_section',
                    'titleVi': f'Đáy tròn $R = {r_base}$ · thiết diện tam giác đều',
                    'params': {
                        'shape': 'equilateral_cross_section',
                        'radius': r_base,
                        'unit': '',
                    },
                },
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s, ans_s.replace(',', '.')],
                    'maxChars': 4,
                    'roundingRuleVi': 'Làm tròn đến hàng phần trăm.' if vol < 10 else 'Làm tròn đến hàng phần mười.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Xác định cạnh tam giác đều theo dây cung $2\\sqrt{R^2-x^2}$ rồi lấy tích phân $V = \\int_{-R}^{R} S(x)\\,dx$.',
                    'stepByStepVi': [
                        f'Bước 1: Cạnh thiết diện tại $x$ là $s(x) = 2\\sqrt{{{r_base}^2 - x^2}}$.',
                        f'Bước 2: Diện tích tam giác đều $S(x) = \\frac{{\\sqrt{{3}}}}{{4}}s(x)^2 = \\sqrt{{3}}({r_base}^2 - x^2)$.',
                        f'Bước 3: $V = \\int_{{-{r_base}}}^{{{r_base}}} \\sqrt{{3}}({r_base}^2 - x^2)\\,dx = \\frac{{4\\sqrt{{3}}}}{{3}}\\cdot {r_base}^3 \\approx {vol:.3f} \\approx {ans_s}$.',
                    ],
                    'commonMistakeVi': 'Lấy cạnh tam giác chỉ bằng nửa dây cung $\\sqrt{R^2-x^2}$ (làm thể tích nhỏ đi 4 lần).',
                    'howToFixVi': 'Vẽ rõ đáy tròn cắt bởi đường thẳng $x = x_0$: dây cung luôn dài $2|y| = 2\\sqrt{R^2-x^2}$.',
                    'keyFormulaVi': '$V = \\int_{-R}^{R} \\sqrt{3}(R^2 - x^2)\\,dx = \\frac{4\\sqrt{3}}{3}R^3$.',
                },
            }

        if sa_arch == 'sa_trung_binh_ghep_nhom_12':
            # 4 nhóm: [10;20), [20;30), [30;40), [40;50) đại diện 15, 25, 35, 45 với tổng tần số 20 để số trung bình chẵn hoặc 1 chữ số thập phân!
            n1, n2, n3 = rng.choice([(4, 6, 6), (2, 8, 6), (4, 8, 4), (6, 4, 6), (3, 7, 5), (5, 5, 6), (2, 6, 8)])
            n4 = 20 - (n1 + n2 + n3)
            mean_val = (15 * n1 + 25 * n2 + 35 * n3 + 45 * n4) / 20.0
            ans_s = str(int(mean_val)) if float(mean_val).is_integer() else f'{mean_val:.1f}'.replace('.', ',')
            return {
                'archetypeKey': sa_arch,
                'topic': 'mau_so_lieu_ghep_nhom',
                'topicTitleVi': 'Số trung bình của mẫu số liệu ghép nhóm',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần III · Trả lời ngắn',
                'contextPassageVi': (
                    f'Thống kê thời gian tự giải đề của 20 học sinh theo 4 nhóm phút thu được tần số: '
                    f'[10; 20): {n1} học sinh; [20; 30): {n2} học sinh; [30; 40): {n3} học sinh; [40; 50): {n4} học sinh.'
                ),
                'stem': f'Với bảng tần số ({n1}; {n2}; {n3}; {n4}) của 20 học sinh trên, thời gian trung bình bằng bao nhiêu phút?',
                'diagramSpec': {
                    'kind': 'bar_chart',
                    'titleVi': 'Tần số 4 nhóm thời gian tự giải đề (20 học sinh)',
                    'params': {
                        'bars': [
                            {'label': '[10;20)', 'value': n1},
                            {'label': '[20;30)', 'value': n2},
                            {'label': '[30;40)', 'value': n3},
                            {'label': '[40;50)', 'value': n4},
                        ],
                    },
                },
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s, ans_s.replace(',', '.')],
                    'maxChars': 4,
                    'roundingRuleVi': 'Viết chính xác đến 1 chữ số thập phân nếu lẻ.',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Lấy giá trị đại diện c_i của mỗi nhóm nhân tần số n_i rồi chia tổng cỡ mẫu N = 20.',
                    'stepByStepVi': [
                        'Bước 1: Giá trị đại diện 4 nhóm lần lượt là 15; 25; 35; 45.',
                        f'Bước 2: Trung bình x̄ = (15·{n1} + 25·{n2} + 35·{n3} + 45·{n4}) / 20 = {ans_s} phút.',
                    ],
                    'commonMistakeVi': 'Lấy đầu mút trái của nhóm thay vì trung điểm nhóm làm giá trị đại diện.',
                    'howToFixVi': 'Giá trị đại diện nhóm [a; b) luôn là (a + b)/2.',
                    'keyFormulaVi': 'x̄ = (∑ n_i · c_i) / N.',
                },
            }

        if sa_arch == 'sa_chi_phi_toi_uu_12':
            q_best = rng.choice([15, 20, 25, 30, 40])
            k_inv = q_best * q_best
            c_base = rng.randint(10, 40)
            # C(x) = x + k_inv / x + c_base (x > 0) => C'(x) = 1 - k_inv/x^2 = 0 <=> x = q_best
            ans_s = str(q_best)
            return {
                'archetypeKey': sa_arch,
                'topic': 'ung_dung_dao_ham_toi_uu',
                'topicTitleVi': 'Tối ưu chi phí vận hành bằng đạo hàm',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'SHORT_ANSWER',
                'examPart': 3,
                'examPartLabelVi': 'Phần III · Trả lời ngắn',
                'contextPassageVi': '',
                'stem': (
                    f'Chi phí trung bình cho mỗi chuyến xe vận tải chạy với tốc độ không đổi x (km/h, x > 0) được mô hình hóa bởi '
                    f'C(x) = x + {k_inv}/x + {c_base} (nghìn đồng). Hỏi xe chạy ở tốc độ x bằng bao nhiêu km/h thì chi phí C(x) nhỏ nhất?'
                ),
                'shortAnswer': {
                    'canonical': ans_s,
                    'acceptedVariants': [ans_s, f'{ans_s},0'],
                    'maxChars': 4,
                    'roundingRuleVi': 'Điền số nguyên dương (km/h).',
                    'numericTrapsVi': {},
                },
                'solution': {
                    'coreMethodVi': 'Tính đạo hàm C\'(x) = 0 trên miền x > 0 (hoặc dùng BĐT AM-GM cho x + k/x).',
                    'stepByStepVi': [
                        f'Bước 1: Với x > 0, tính đạo hàm C\'(x) = 1 - {k_inv}/x².',
                        f'Bước 2: Cho C\'(x) = 0 ⇔ x² = {k_inv} ⇔ x = {ans_s} km/h (vì x > 0, C đổi dấu từ - sang +).',
                    ],
                    'commonMistakeVi': 'Trả lời giá trị C_min thay vì tốc độ x làm chi phí nhỏ nhất.',
                    'howToFixVi': 'Đọc kỹ câu hỏi: hỏi "tốc độ x bằng bao nhiêu" ⇒ trả lời nghiệm x.',
                    'keyFormulaVi': '(x + k/x)\' = 1 - k/x² = 0 ⇔ x = √k (x > 0).',
                },
            }

        # sa_quang_duong_phanh_12
        decel = rng.choice([2, 4, 6])
        t_brk = rng.randint(3, 28)
        v_init = decel * t_brk
        dist = v_init * t_brk - (decel * t_brk * t_brk) // 2
        ans_s = str(dist)
        return {
            'archetypeKey': 'sa_quang_duong_phanh_12',
            'topic': 'nguyen_ham_tich_phan',
            'topicTitleVi': 'Ứng dụng tích phân tính quãng đường chuyển động thực tế',
            'sourceLabelVi': bp_badge,
            'questionFormat': 'SHORT_ANSWER',
            'examPart': 3,
            'examPartLabelVi': 'Phần III · Trả lời ngắn',
            'contextPassageVi': '',
            'stem': (
                f'Một ô tô điện đang chạy với vận tốc {v_init} m/s thì người lái đạp phanh; từ thời điểm đó xe chuyển động chậm dần '
                f'với vận tốc v(t) = {v_init} - {decel}t (m/s). Hỏi từ lúc đạp phanh đến khi dừng hẳn, ô tô đi thêm bao nhiêu mét?'
            ),
            'shortAnswer': {
                'canonical': ans_s,
                'acceptedVariants': [ans_s, f'{ans_s},0'],
                'maxChars': 4,
                'roundingRuleVi': 'Làm tròn đến hàng đơn vị.',
                'numericTrapsVi': {
                    str(v_init * t_brk): 'Lỗi quên trừ phần giảm tốc (1/2)at² khi tính tích phân quãng đường!',
                },
            },
            'solution': {
                'coreMethodVi': 'Giải v(t) = 0 tìm thời điểm dừng t_dừng, sau đó tính tích phân s = ∫₀^(t_dừng) v(t)dt.',
                'stepByStepVi': [
                    f'Bước 1: Xe dừng hẳn khi v(t) = 0 ⇔ {v_init} - {decel}t = 0 ⇔ t = {t_brk} giây.',
                    f'Bước 2: Quãng đường s = ∫₀^{t_brk} ({v_init} - {decel}t)dt = {v_init}·{t_brk} - {decel // 2}·{t_brk}² = {ans_s} m.',
                ],
                'commonMistakeVi': 'Không tìm thời điểm xe dừng hẳn trước khi lấy cận tích phân.',
                'howToFixVi': 'Luôn giải v(t) = 0 để khóa cận trên của tích phân quãng đường.',
                'keyFormulaVi': 's = ∫_(t₁)^(t₂) v(t)dt.',
            },
        }

    # Tiếng Anh đa dạng cấu trúc chuẩn đề mới QĐ 764
    if subject == 'TIENG_ANH':
        en_variant = rng.choice(['inversion', 'leaflet_green', 'ai_education_cloze'])
        if en_variant == 'inversion':
            adv = rng.choice(['Hardly', 'Scarcely'])
            conj = 'when'
            subj_en = rng.choice(['the science team', 'our study group', 'the research committee'])
            opts, diags, c_i = _shuffle_mcq_options(
                rng,
                [
                    f'{adv} had {subj_en} finalized the prototype {conj}',
                    f'{adv} {subj_en} had finalized the prototype {conj}',
                    f'{adv} did {subj_en} finalize the prototype than',
                    f'No sooner had {subj_en} finalized the prototype {conj}',
                ],
                [
                    f'Chính xác: Cấu trúc đảo ngữ "{adv} + had + S + V3/ed + {conj} + S + V2/ed".',
                    f'Lỗi quên đảo trợ động từ "had" lên trước chủ ngữ "{subj_en}"!',
                    'Lỗi dùng sai cặp liên từ ("Hardly/Scarcely" đi với "when", không đi với "than")!',
                    'Lỗi dùng "No sooner ... when" thay vì cặp chuẩn "No sooner ... than"!',
                ],
            )
            return {
                'topic': 'grammar_vocabulary_collocation',
                'topicTitleVi': 'Đảo ngữ nâng cao & Sự phối thì (Tiếng Anh THPT)',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'MULTIPLE_CHOICE',
                'examPart': 1,
                'examPartLabelVi': 'Phần 1 · Chọn 1 đáp án',
                'contextPassageVi': (
                    f'TECH INNOVATION DIGEST {exam_year}:\n'
                    f'____ (1) the national STEM jury announced an unexpected live stress-test round.'
                ),
                'stem': 'Choose the grammatically and contextually accurate clause to fill in blank (1):',
                'options': opts,
                'correctIndex': c_i,
                'optionDiagnosticsVi': diags,
                'solution': {
                    'coreMethodVi': 'Khóa đúng cặp liên từ đảo ngữ quá khứ hoàn thành: Hardly/Scarcely + had + S + V3 + when vs No sooner + had + S + V3 + than.',
                    'stepByStepVi': [
                        f'Bước 1: Đứng đầu câu là trạng từ phủ định "{adv}" ⇒ bắt buộc đảo "had" lên trước chủ ngữ.',
                        'Bước 2: Kiểm tra cặp liên từ: Hardly/Scarcely đi với "when", còn No sooner đi với "than".',
                    ],
                    'commonMistakeVi': 'Nhầm lẫn giữa "Hardly ... than" và "No sooner ... when".',
                    'howToFixVi': 'Ghi nhớ mẹo chữ cái: No soonER (so sánh hơn) → đi với THaN!',
                    'keyFormulaVi': 'Hardly/Scarcely + had + S + V3/ed + when + S + V2/ed.',
                },
            }
        if en_variant == 'leaflet_green':
            opts, diags, c_i = _shuffle_mcq_options(
                rng,
                ['bring about', 'put off', 'look up to', 'give in'],
                [
                    'Chính xác: "bring about" = mang lại / tạo ra (thay đổi tích cực cho môi trường).',
                    'Lỗi nghĩa: "put off" = trì hoãn, không hợp với ngữ cảnh hành động xanh.',
                    'Lỗi nghĩa: "look up to" = kính trọng, chỉ dùng với người.',
                    'Lỗi nghĩa: "give in" = nhượng bộ, bỏ cuộc.',
                ],
            )
            return {
                'topic': 'announcement_leaflet_cloze',
                'topicTitleVi': 'Green Living Leaflet Cloze (Tiếng Anh 12)',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'MULTIPLE_CHOICE',
                'examPart': 1,
                'examPartLabelVi': 'Phần 1 · Chọn 1 đáp án',
                'contextPassageVi': (
                    f'GREEN CAMPUS CAMPAIGN {exam_year} — ANNOUNCEMENT:\n'
                    'Join our weekend clean-up and swap plastic bottles for reusable cups. '
                    'Small daily habits can ____ (1) lasting improvements in our school environment.'
                ),
                'stem': 'Choose the best phrasal verb to complete blank (1):',
                'options': opts,
                'correctIndex': c_i,
                'optionDiagnosticsVi': diags,
                'solution': {
                    'coreMethodVi': 'Xét cụm động từ kết hợp tự nhiên với danh từ "lasting improvements".',
                    'stepByStepVi': [
                        'Bước 1: Ngữ cảnh kêu gọi thói quen nhỏ hằng ngày tạo ra cải thiện bền vững.',
                        'Bước 2: "bring about + changes/improvements" mang nghĩa tạo ra kết quả tích cực.',
                    ],
                    'commonMistakeVi': 'Chọn nhầm cụm động từ phổ thông mà không xét tân ngữ phía sau.',
                    'howToFixVi': 'Học cụm động từ theo collocation: bring about change, cut down on waste.',
                    'keyFormulaVi': 'bring about + noun (cause something to happen).',
                },
            }
        opts, diags, c_i = _shuffle_mcq_options(
            rng,
            ['b - a - c', 'a - c - b', 'c - b - a', 'b - c - a'],
            [
                'Chính xác: Mở lời bằng lời chào/chủ đề (b), đưa lí do/dẫn chứng (a), rồi kết bằng lời khuyên/kêu gọi (c).',
                'Lỗi mạch văn: câu (a) chứa từ nối hệ quả nên không thể mở đầu.',
                'Lỗi mạch văn: câu kết (c) không đứng đầu đoạn trao đổi.',
                'Lỗi liên kết: (c) phải đi sau luận điểm (a) để chốt ý hợp lí.',
            ],
        )
        return {
            'topic': 'sentence_paragraph_arrangement',
            'topicTitleVi': 'Dialogue & Paragraph Arrangement (Tiếng Anh 12)',
            'sourceLabelVi': bp_badge,
            'questionFormat': 'MULTIPLE_CHOICE',
            'examPart': 1,
            'examPartLabelVi': 'Phần 1 · Chọn 1 đáp án',
            'contextPassageVi': (
                'a. As a result, students can verify sources faster before sharing online.\n'
                'b. Digital literacy workshops are becoming essential at high schools.\n'
                'c. Therefore, every class should schedule at least one session each semester.'
            ),
            'stem': 'Choose the best arrangement of sentences (a–c) to form a cohesive paragraph:',
            'options': opts,
            'correctIndex': c_i,
            'optionDiagnosticsVi': diags,
            'solution': {
                'coreMethodVi': 'Xác định câu chủ đề mở đầu không có từ nối hệ quả, sau đó bám liên từ "As a result" → "Therefore".',
                'stepByStepVi': [
                    'Bước 1: Câu (b) giới thiệu chủ đề chung "Digital literacy workshops".',
                    'Bước 2: Câu (a) nêu kết quả trực tiếp ("As a result").',
                    'Bước 3: Câu (c) chốt khuyến nghị ("Therefore") → thứ tự đúng: b - a - c.',
                ],
                'commonMistakeVi': 'Bỏ qua tín hiệu liên từ nối nhân – quả giữa các câu.',
                'howToFixVi': 'Luôn gạch chân discourse markers: First, As a result, However, Therefore.',
                'keyFormulaVi': 'Topic sentence → Effect (As a result) → Conclusion (Therefore).',
            },
        }

    # ==================== 2. HÓA HỌC / VẬT LÍ / SINH HỌC / TIN HỌC ĐA CHƯƠNG (MCQ) ====================
    if subject == 'VAT_LY' and q_format == 'MULTIPLE_CHOICE':
        from app.services.t221_expanded_subject_bank import build_expanded_vat_ly

        exp_vl_mcq = build_expanded_vat_ly(
            rng, q_format='MULTIPLE_CHOICE', bp_badge=bp_badge, slot_index=slot_index, used_archetypes=used_archetypes
        )
        if exp_vl_mcq is not None:
            return exp_vl_mcq

    if subject == 'HOA_HOC' and q_format == 'MULTIPLE_CHOICE':
        if used_archetypes is not None and slot_index >= 1:
            from app.services.t221_expanded_subject_bank import build_expanded_hoa_hoc

            exp_hh_mcq = build_expanded_hoa_hoc(
                rng, q_format='MULTIPLE_CHOICE', bp_badge=bp_badge, slot_index=slot_index, used_archetypes=used_archetypes
            )
            if exp_hh_mcq is not None:
                return exp_hh_mcq
        chem_arch = rng.choice(['pin_dien_12', 'este_xa_phong_12', 'amino_axit_12', 'dien_phan_12'])
        if chem_arch == 'pin_dien_12':
            pairs = [
                ('Zn²⁺/Zn', -0.76, 'Cu²⁺/Cu', 0.34),
                ('Fe²⁺/Fe', -0.44, 'Ag⁺/Ag', 0.80),
                ('Zn²⁺/Zn', -0.76, 'Ag⁺/Ag', 0.80),
                ('Mg²⁺/Mg', -2.37, 'Cu²⁺/Cu', 0.34),
                ('Al³⁺/Al', -1.66, 'Fe²⁺/Fe', -0.44),
                ('Ni²⁺/Ni', -0.26, 'Ag⁺/Ag', 0.80),
                ('Cu²⁺/Cu', 0.34, 'Ag⁺/Ag', 0.80),
            ]
            anode_lbl, e_an, cathode_lbl, e_cat = rng.choice(pairs)
            temp_tag = rng.choice(['25°C', 'điều kiện chuẩn 298K'])
            e_pin = round(e_cat - e_an, 2)
            w_sum = round(abs(e_cat + e_an), 2)
            w_neg = round(-e_pin, 2)
            w_half = round(e_pin / 2.0, 2)
            opts, diags, c_i = _shuffle_mcq_options(
                rng,
                [f'{e_pin:.2f} V', f'{w_sum:.2f} V', f'{w_neg:.2f} V', f'{w_half:.2f} V'],
                [
                    f'Chính xác: E°_pin = E°_cathode - E°_anode = ({e_cat:.2f}) - ({e_an:.2f}) = {e_pin:.2f} V.',
                    'Lỗi cộng trị tuyệt đối hai thế điện cực chuẩn hoặc quên dấu âm ở cực anode!',
                    'Lỗi trừ ngược E°_anode - E°_cathode làm sức điện động âm!',
                    'Lỗi chia đôi sức điện động chuẩn của pin Galvani!',
                ],
            )
            return {
                'topic': 'pin_dien_hoa_12',
                'topicTitleVi': 'Pin điện hóa & Thế điện cực chuẩn (Hóa học 12)',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'MULTIPLE_CHOICE',
                'examPart': 1,
                'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án (Pin điện - Điện phân)',
                'contextPassageVi': '',
                'stem': (
                    f'Ở {temp_tag}, ghép hai điện cực chuẩn {anode_lbl} (E° = {e_an:+.2f} V) '
                    f'và {cathode_lbl} (E° = {e_cat:+.2f} V) thành pin Galvani. Sức điện động chuẩn E°_pin của pin bằng:'
                ),
                'options': opts,
                'correctIndex': c_i,
                'optionDiagnosticsVi': diags,
                'solution': {
                    'coreMethodVi': 'Xác định cực cathode có E° lớn hơn, anode có E° nhỏ hơn rồi tính E°_pin = E°(+) - E°(-).',
                    'stepByStepVi': [
                        f'Bước 1: Vì {e_cat:+.2f} V > {e_an:+.2f} V nên cathode là {cathode_lbl}, anode là {anode_lbl}.',
                        f'Bước 2: E°_pin = E°_cathode - E°_anode = {e_cat:.2f} - ({e_an:.2f}) = {e_pin:.2f} V.',
                    ],
                    'commonMistakeVi': 'Lấy tổng hoặc trừ ngược dấu âm thế điện cực chuẩn.',
                    'howToFixVi': 'Luôn viết rõ hai nửa phản ứng oxi hóa - khử và dùng hiệu số E°(lớn) - E°(nhỏ).',
                    'keyFormulaVi': 'E°_pin = E°_cathode - E°_anode.',
                },
            }
        if chem_arch == 'este_xa_phong_12':
            mol_e = rng.choice([0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.5])
            est_name, m_mol_e, salt_name, m_mol_s = rng.choice([
                ('methyl acetate (CH₃COOCH₃)', 74, 'CH₃COONa', 82),
                ('ethyl acetate (CH₃COOC₂H₅)', 88, 'CH₃COONa', 82),
                ('methyl formate (HCOOCH₃)', 60, 'HCOONa', 68),
                ('ethyl propionate (C₂H₅COOC₂H₅)', 102, 'C₂H₅COONa', 96),
            ])
            m_in = round(mol_e * m_mol_e, 2)
            m_salt = round(mol_e * m_mol_s, 2)
            opts, diags, c_i = _shuffle_mcq_options(
                rng,
                [
                    f'{m_salt:.2f} gam'.replace('.00', ''),
                    f'{round(m_in + mol_e * 40, 2):.2f} gam'.replace('.00', ''),
                    f'{round(m_salt * 0.5, 2):.2f} gam'.replace('.00', ''),
                    f'{round(mol_e * 60, 2):.2f} gam'.replace('.00', ''),
                ],
                [
                    f'Chính xác: n_ester = {m_in}/{m_mol_e} = {mol_e} mol ⇒ m_{salt_name} = {mol_e}×{m_mol_s} = {m_salt} g.',
                    'Lỗi cộng thẳng khối lượng NaOH vào ester mà quên trừ khối lượng ancol bay hơi!',
                    'Lỗi chia đôi số mol phản ứng 1:1!',
                    'Lỗi lấy nhầm phân tử khối acid 60 thay vì muối natri.',
                ],
            )
            return {
                'topic': 'ester_lipid_12',
                'topicTitleVi': 'Ester – Lipid & Phản ứng xà phòng hóa (Hóa học 12)',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'MULTIPLE_CHOICE',
                'examPart': 1,
                'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án (Ester - Xà phòng hóa)',
                'contextPassageVi': '',
                'stem': (
                    f'Đun nóng hoàn toàn {m_in:g} gam {est_name} với dung dịch NaOH vừa đủ. '
                    f'Cô cạn cẩn thận dung dịch sau phản ứng thu được bao nhiêu gam muối khan {salt_name}?'
                ),
                'options': opts,
                'correctIndex': c_i,
                'optionDiagnosticsVi': diags,
                'solution': {
                    'coreMethodVi': 'Tính số mol ester n = m / M_ester, suy ra n_muối = n_ester rồi nhân M_muối.',
                    'stepByStepVi': [
                        f'Bước 1: n = {m_in:g} / {m_mol_e} = {mol_e} mol.',
                        f'Bước 2: m({salt_name}) = {mol_e} × {m_mol_s} = {m_salt:g} gam.',
                    ],
                    'commonMistakeVi': 'Nhầm phân tử khối muối với acid tương ứng hoặc quên ancol.',
                    'howToFixVi': 'Kiểm tra nguyên tử khối Na = 23 khi tính M_muối RCOONa.',
                    'keyFormulaVi': 'n(RCOONa) = n(RCOOR\').',
                },
            }
        if chem_arch == 'dien_phan_12':
            i_amp = rng.choice([2.0, 2.5, 4.0, 5.0, 8.0, 10.0])
            t_min = rng.choice([16, 32, 48, 64])
            # CuSO4 -> Cu (M=64, n=2): m = (64 * I * t) / (2 * 96500)
            t_sec = t_min * 60 + 5 * (t_min // 16)
            ne_val = round((i_amp * t_sec) / 96500.0, 3)
            m_cu = round((64.0 * ne_val) / 2.0, 2)
            opts, diags, c_i = _shuffle_mcq_options(
                rng,
                [f'{m_cu:.2f} gam', f'{m_cu * 2:.2f} gam', f'{m_cu * 0.5:.2f} gam', f'{round(m_cu + 1.6, 2):.2f} gam'],
                [
                    f'Chính xác: m_Cu = (64 × I × t) / (2 × 96500) ≈ {m_cu:.2f} gam.',
                    'Lỗi quên chia hóa trị n = 2 của ion Cu²⁺ trong công thức Faraday!',
                    'Lỗi chia dư thêm 2 lần thời gian điện phân.',
                    'Lỗi nhầm nguyên tử khối Cu = 64 với Zn hoặc Fe.',
                ],
            )
            return {
                'topic': 'dien_phan_12',
                'topicTitleVi': 'Điện phân dung dịch & Định luật Faraday (Hóa học 12)',
                'sourceLabelVi': bp_badge,
                'questionFormat': 'MULTIPLE_CHOICE',
                'examPart': 1,
                'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án (Pin điện - Điện phân)',
                'contextPassageVi': '',
                'stem': (
                    f'Điện phân dung dịch CuSO₄ dư bằng điện cực trơ với cường độ dòng điện không đổi I = {i_amp:g} A '
                    f'trong thời gian t = {t_sec} giây (F = 96500 C/mol). Khối lượng Cu (M = 64) bám lên cathode gần nhất với giá trị nào?'
                ),
                'options': opts,
                'correctIndex': c_i,
                'optionDiagnosticsVi': diags,
                'solution': {
                    'coreMethodVi': 'Áp dụng công thức Faraday m = (A·I·t) / (n·F) với A_Cu = 64, n = 2.',
                    'stepByStepVi': [
                        f'Bước 1: Số mol electron trao đổi n_e = (I·t)/F = ({i_amp:g}×{t_sec})/96500 ≈ {ne_val:.3f} mol.',
                        f'Bước 2: n_Cu = n_e / 2 ⇒ m_Cu = 64 × ({ne_val:.3f}/2) ≈ {m_cu:.2f} gam.',
                    ],
                    'commonMistakeVi': 'Quên hệ số trao đổi n = 2 của Cu²⁺ + 2e → Cu.',
                    'howToFixVi': 'Luôn viết bán phản ứng cathode Cu²⁺ + 2e → Cu trước khi thế số.',
                    'keyFormulaVi': 'm = (A · I · t) / (n · F).',
                },
            }
        # amino_axit_12
        aa_name, m_aa, m_salt_hcl = rng.choice([
            ('Glycine (Gly, M = 75)', 75, 111.5),
            ('Alanine (Ala, M = 89)', 89, 125.5),
            ('Valine (Val, M = 117)', 117, 153.5),
            ('Lysine (Lys, M = 146, 2 nhóm -NH₂)', 146, 219.0),
        ])
        mol_aa = rng.choice([0.1, 0.12, 0.2, 0.25, 0.3, 0.4])
        m_aa_in = round(mol_aa * m_aa, 2)
        m_hcl_salt = round(mol_aa * m_salt_hcl, 2)
        opts, diags, c_i = _shuffle_mcq_options(
            rng,
            [
                f'{m_hcl_salt:.2f} gam'.replace('.00', ''),
                f'{round(m_aa_in + mol_aa * 18.0, 2):.2f} gam'.replace('.00', ''),
                f'{round(m_hcl_salt - 3.65, 2):.2f} gam'.replace('.00', ''),
                f'{round(m_aa_in * 1.15, 2):.2f} gam'.replace('.00', ''),
            ],
            [
                f'Chính xác: n_aa = {m_aa_in:g}/{m_aa} = {mol_aa} mol ⇒ m_muối = {mol_aa}×{m_salt_hcl} = {m_hcl_salt:g} gam.',
                'Lỗi cộng khối lượng nước thay vì HCl (M = 36,5)!',
                'Lỗi tính sai phân tử khối HCl.',
                'Lỗi tính nhầm hệ số phản ứng acid-base.',
            ],
        )
        return {
            'topic': 'amine_amino_axit_12',
            'topicTitleVi': 'Amine, Amino acid & Peptide (Hóa học 12)',
            'sourceLabelVi': bp_badge,
            'questionFormat': 'MULTIPLE_CHOICE',
            'examPart': 1,
            'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án (Amino acid - Peptide)',
            'contextPassageVi': '',
            'stem': (
                f'Cho {m_aa_in:g} gam {aa_name} tác dụng hoàn toàn với dung dịch HCl dư. '
                'Cô cạn dung dịch sau phản ứng thu được bao nhiêu gam muối clorua khan?'
            ),
            'options': opts,
            'correctIndex': c_i,
            'optionDiagnosticsVi': diags,
            'solution': {
                'coreMethodVi': 'Bảo toàn khối lượng m_muối = m_amino acid + m_HCl phản ứng.',
                'stepByStepVi': [
                    f'Bước 1: n(amino acid) = {m_aa_in:g} / {m_aa} = {mol_aa} mol.',
                    f'Bước 2: m_muối = {mol_aa} × {m_salt_hcl} = {m_hcl_salt:g} gam.',
                ],
                'commonMistakeVi': 'Quên kiểm tra số nhóm -NH₂ của Lysine (cộng 2 phân tử HCl).',
                'howToFixVi': 'Đếm số nhóm -NH₂ trước khi tính số mol HCl phản ứng.',
                'keyFormulaVi': 'm_muối = m_aa + n_NH2 · 36,5.',
            },
        }

    topic_clean = topic_title_vi or bp['topicTitleVi']
    if subject == 'CONG_NGHE_CN':
        # Giữ câu đầu từng dạng chuẩn T182 (3 pha), khi đã dùng mới xoay sang kho đa dạng CN Công nghiệp (không lẫn NN)
        cn_default_key = 'cong_nghe_cn_mach_ba_pha_tf' if q_format == 'TRUE_FALSE' else 'cong_nghe_cn_mach_ba_pha_mcq'
        if used_archetypes is not None and cn_default_key in used_archetypes:
            from app.services.t221_expanded_subject_bank import build_expanded_cong_nghe_cn

            exp_cn = build_expanded_cong_nghe_cn(
                rng, q_format=q_format, bp_badge=bp_badge, slot_index=slot_index, used_archetypes=used_archetypes
            )
            if exp_cn is not None:
                return exp_cn
        if q_format == 'TRUE_FALSE':
            u_wire = rng.choice([380, 660])
            u_phase = 220 if u_wire == 380 else 380
            return {
                'archetypeKey': 'cong_nghe_cn_mach_ba_pha_tf',
                'topic': topic or bp['topicId'],
                'topicTitleVi': topic_clean,
                'sourceLabelVi': bp_badge,
                'questionFormat': 'TRUE_FALSE',
                'examPart': 2,
                'examPartLabelVi': 'Phần 2 · Đúng / Sai 4 ý',
                'contextPassageVi': '',
                'stem': (
                    f'Mạng điện xoay chiều 3 pha có điện áp dây chuẩn $U_d = {u_wire}\\text{{ V}}$ '
                    'cung cấp điện cho phân xưởng gồm nhóm động cơ và hệ thống đèn chiếu sáng. '
                    'Xét tính Đúng / Sai của 4 nhận định kỹ thuật điện – cơ khí sau:'
                ),
                'statements': [
                    {'key': 'a', 'textVi': f'Khi nối tải đối xứng hình sao (Y) không dây trung tính vào lưới trên, điện áp pha là $U_p = {u_phase}\\text{{ V}}$.', 'isTrue': True, 'explanationVi': f'a) Đúng: Nối sao có $U_p = U_d / \\sqrt{{3}} \\approx {u_phase}\\text{{ V}}$.'},
                    {'key': 'b', 'textVi': 'Ở chế độ nối hình tam giác (Δ), dòng điện dây luôn bằng dòng điện pha ($I_d = I_p$).', 'isTrue': False, 'explanationVi': 'b) Sai: Nối tam giác có $U_d = U_p$ và $I_d = \\sqrt{3}\\cdot I_p$.'},
                    {'key': 'c', 'textVi': 'Dây trung tính nối với điểm chung của 3 pha giúp giữ điện áp pha trên các tải sinh hoạt ổn định khi tải không đối xứng.', 'isTrue': True, 'explanationVi': 'c) Đúng: Nhờ dây trung tính mà khi tắt bớt thiết bị ở 1 pha, các pha khác không bị quá áp.'},
                    {'key': 'd', 'textVi': 'Khi gia công trục thép chịu xoắn lớn trên máy tiện CNC, không cần quan tâm giới hạn bền vật liệu và khe hở lắp ghép.', 'isTrue': False, 'explanationVi': 'd) Sai: Chi tiết truyền động bắt buộc kiểm tra giới hạn bền và dung sai lắp ghép chuẩn.'},
                ],
                'solution': {
                    'coreMethodVi': 'Phân biệt công thức nối sao (Y) và tam giác (Δ) trong hệ thống điện 3 pha, kết hợp kiến thức vật liệu cơ khí.',
                    'stepByStepVi': [
                        f'Bước 1: Nối sao (Y) ⇒ $U_p = U_d/\\sqrt{{3}} \\approx {u_phase}\\text{{ V}}$ (a Đúng); nối tam giác có $I_d = \\sqrt{{3}}I_p$ (b Sai).',
                        'Bước 2: Dây trung tính ổn định điện áp pha khi tải lệch (c Đúng); chi tiết trục truyền lực phải đạt bền và dung sai (d Sai).',
                    ],
                    'commonMistakeVi': 'Nhầm quan hệ căn 3 giữa nối sao và nối tam giác.',
                    'howToFixVi': 'Ghi nhớ: Sao (Y) chia $\\sqrt{3}$ điện áp; Tam giác (Δ) chia $\\sqrt{3}$ dòng điện.',
                    'keyFormulaVi': 'Sao (Y): $U_d = \\sqrt{3}U_p$; Tam giác (Δ): $I_d = \\sqrt{3}I_p$.',
                },
            }
        u_d = 380
        opts, diags, c_i = _shuffle_mcq_options(
            rng,
            ['220 V', '380 V', '658 V', '110 V'],
            [
                'Chính xác: Nối sao (Y) có $U_p = U_d / \\sqrt{3} = 380 / 1{,}73 \\approx 220\\text{ V}$.',
                'Lỗi nhầm sang nối tam giác (Δ): chỉ nối tam giác mới có $U_p = U_d = 380\\text{ V}$.',
                'Lỗi nhân thêm $\\sqrt{3}$ thay vì chia $\\sqrt{3}$.',
                'Lỗi chia đôi giá trị điện áp pha chuẩn.',
            ],
        )
        return {
            'archetypeKey': 'cong_nghe_cn_mach_ba_pha_mcq',
            'topic': topic or bp['topicId'],
            'topicTitleVi': topic_clean,
            'sourceLabelVi': bp_badge,
            'questionFormat': 'MULTIPLE_CHOICE',
            'examPart': 1,
            'examPartLabelVi': 'Phần 1 · Chọn 1 đáp án',
            'contextPassageVi': '',
            'stem': (
                f'Trong chuyên đề {topic_clean}, một tải ba pha đối xứng nối hình sao (Y) được đấu vào lưới điện 3 pha '
                f'có điện áp dây $U_d = {u_d}\\text{{ V}}$ (lấy $\\sqrt{{3}} \\approx 1{{,}}73$). Điện áp pha $U_p$ đặt lên mỗi nhánh tải bằng bao nhiêu?'
            ),
            'options': opts,
            'correctIndex': c_i,
            'optionDiagnosticsVi': diags,
            'solution': {
                'coreMethodVi': 'Áp dụng công thức liên hệ điện áp dây – pha trong mạch ba pha nối hình sao (Y).',
                'stepByStepVi': [
                    'Bước 1: Nối sao (Y) có công thức $U_d = \\sqrt{3} \\cdot U_p$.',
                    'Bước 2: Suy ra $U_p = 380 / 1{,}732 \\approx 220\\text{ V}$.',
                ],
                'commonMistakeVi': 'Nhầm nối hình sao (Y) với nối tam giác (Δ).',
                'howToFixVi': 'Mẹo nhớ: Nối sao chia $\\sqrt{3}$ điện áp; nối tam giác giữ nguyên điện áp dây.',
                'keyFormulaVi': '$U_p = U_d / \\sqrt{3}$.',
            },
        }

    if subject == 'CONG_NGHE_NN':
        # Giữ câu đầu từng dạng chuẩn T182 (đất chua pH / thủy sản RAS), khi đã dùng mới xoay sang kho đa dạng CN Nông nghiệp (không lẫn CN)
        nn_default_key = 'cong_nghe_nn_thuy_san_ras_tf' if q_format == 'TRUE_FALSE' else 'cong_nghe_nn_dat_chua_mcq'
        if used_archetypes is not None and nn_default_key in used_archetypes:
            from app.services.t221_expanded_subject_bank import build_expanded_cong_nghe_nn

            exp_nn = build_expanded_cong_nghe_nn(
                rng, q_format=q_format, bp_badge=bp_badge, slot_index=slot_index, used_archetypes=used_archetypes
            )
            if exp_nn is not None:
                return exp_nn
        if q_format == 'TRUE_FALSE':
            return {
                'archetypeKey': 'cong_nghe_nn_thuy_san_ras_tf',
                'topic': topic or bp['topicId'],
                'topicTitleVi': topic_clean,
                'sourceLabelVi': bp_badge,
                'questionFormat': 'TRUE_FALSE',
                'examPart': 2,
                'examPartLabelVi': 'Phần 2 · Đúng / Sai 4 ý',
                'contextPassageVi': '',
                'stem': (
                    f'Tại một mô hình ao nuôi thủy sản tuần hoàn (RAS) thuộc chuyên đề {topic_clean}, '
                    'hệ thống cảm biến ghi nhận độ kiềm nhẹ $\\text{pH} = 7{,}6$ và hàm lượng oxy hòa tan $\\text{DO} = 5{,}6\\text{ mg/l}$. '
                    'Xét tính Đúng / Sai của 4 nhận định kỹ thuật Nông – Lâm – Thủy sản sau:'
                ),
                'statements': [
                    {'key': 'a', 'textVi': 'Hàm lượng oxy hòa tan $\\text{DO} = 5{,}6\\text{ mg/l}$ đạt ngưỡng an toàn giúp tôm, cá hô hấp tốt.', 'isTrue': True, 'explanationVi': 'a) Đúng: Ngưỡng DO tối ưu cho đa số thủy sản nuôi thâm canh từ $4\\text{–}5\\text{ mg/l}$ trở lên.'},
                    {'key': 'b', 'textVi': 'Chỉ số $\\text{pH} = 7{,}6$ thể hiện nước ao đang bị chua nặng, cần bón vôi sống lượng lớn ngay.', 'isTrue': False, 'explanationVi': 'b) Sai: $\\text{pH} = 7{,}6$ là kiềm nhẹ rất phù hợp (ngưỡng tối ưu 7,0–8,5).'},
                    {'key': 'c', 'textVi': 'Trong phòng trừ tổng hợp IPM, cần ưu tiên thiên địch và biện pháp sinh học trước khi dùng thuốc hóa học khi vượt ngưỡng gây hại.', 'isTrue': True, 'explanationVi': 'c) Đúng: Đúng nguyên tắc quản lý dịch hại tổng hợp IPM bảo vệ hệ sinh thái.'},
                    {'key': 'd', 'textVi': 'Đất trồng bị chua ($\\text{pH} < 4{,}5$) nên bón tăng liên tục phân đạm sunfat $(\\text{NH}_4)_2\\text{SO}_4$ để trung hòa axit.', 'isTrue': False, 'explanationVi': 'd) Sai: Phân $(\\text{NH}_4)_2\\text{SO}_4$ là phân sinh lý chua, làm đất càng chua thêm.'},
                ],
                'solution': {
                    'coreMethodVi': 'Kiểm tra đồng thời tiêu chuẩn môi trường thủy sản (pH, DO), quản lý dịch hại IPM và tính chất phân bón cải tạo đất.',
                    'stepByStepVi': [
                        'Bước 1: $\\text{DO} = 5{,}6\\text{ mg/l}$ đạt chuẩn (a Đúng), $\\text{pH} = 7{,}6$ là kiềm nhẹ chuẩn ao nuôi (b Sai).',
                        'Bước 2: IPM ưu tiên sinh học và thiên địch (c Đúng); phân đạm sunfat làm tăng độ chua đất (d Sai).',
                    ],
                    'commonMistakeVi': 'Nhầm $\\text{pH} = 7{,}6$ là môi trường axit hoặc nhầm phân sinh lý chua dùng để khử chua.',
                    'howToFixVi': 'Ghi nhớ: $\\text{pH} < 7$ là chua (khử chua bằng vôi $\\text{CaCO}_3/\\text{CaO}$), $7{,}0\\text{–}8{,}5$ phù hợp ao nuôi thủy sản.',
                    'keyFormulaVi': 'Ao nuôi chuẩn: $\\text{pH } 7{,}0\\text{–}8{,}5$; $\\text{DO} \\ge 4{,}5\\text{ mg/l}$.',
                },
            }
        opts, diags, c_i = _shuffle_mcq_options(
            rng,
            [
                'Bón vôi nông nghiệp (CaCO₃ / CaO) kết hợp phân hữu cơ hoai mục trước khi trồng',
                'Bón tăng gấp đôi lượng phân đạm amoni sunfat (NH₄)₂SO₄ qua nhiều vụ',
                'Dẫn nước mặn ven biển ngập ruộng liên tục để rửa phèn',
                'Phun thuốc trừ sâu phổ rộng định kỳ mà không cải tạo đất',
            ],
            [
                'Chính xác: Đất chua ($\\text{pH} = 4{,}2$) cần vôi để trung hòa $\\text{H}^+$ và hữu cơ giúp ổn định kết cấu đất.',
                'Lỗi làm đất chua hơn: $(\\text{NH}_4)_2\\text{SO}_4$ là phân sinh lý chua!',
                'Lỗi gây nhiễm mặn hỏng tầng rễ cây trồng cạn.',
                'Lỗi nhầm bảo vệ thực vật với cải tạo độ phì đất.',
            ],
        )
        return {
            'archetypeKey': 'cong_nghe_nn_dat_chua_mcq',
            'topic': topic or bp['topicId'],
            'topicTitleVi': topic_clean,
            'sourceLabelVi': bp_badge,
            'questionFormat': 'MULTIPLE_CHOICE',
            'examPart': 1,
            'examPartLabelVi': 'Phần 1 · Chọn 1 đáp án',
            'contextPassageVi': '',
            'stem': (
                f'Trong thực hành {topic_clean}, kết quả đo đất trồng phù sa cho thấy độ chua $\\text{{pH}} = 4{{,}}2$. '
                'Biện pháp cải tạo đất đúng kỹ thuật để nâng độ pH lên mức an toàn cho cây trồng là:'
            ),
            'options': opts,
            'correctIndex': c_i,
            'optionDiagnosticsVi': diags,
            'solution': {
                'coreMethodVi': 'Xác định tình trạng đất chua theo chỉ số pH và chọn vật liệu kiềm hóa đất an toàn.',
                'stepByStepVi': [
                    'Bước 1: Đất có $\\text{pH} = 4{,}2 < 5{,}5$ là đất chua cần trung hòa độ axit trao đổi.',
                    'Bước 2: Bón vôi nông nghiệp kết hợp phân hữu cơ hoai mục vừa nâng pH vừa tăng độ tơi xốp cho đất.',
                ],
                'commonMistakeVi': 'Dùng phân đạm sunfat (sinh lý chua) cho đất vốn đã thiếu kiềm.',
                'howToFixVi': 'Đất chua ưu tiên vôi + hữu cơ; tránh phân sinh lý chua.',
                'keyFormulaVi': '$\\text{pH} < 5{,}5 \\Rightarrow$ Đất chua $\\Rightarrow$ Vôi + Hữu cơ.',
            },
        }

    # Mặc định các môn còn lại (Sinh học, Tin học, Ngữ văn, Lịch sử, Địa lí, GDKT&PL):
    # Dùng ngữ cảnh thực tế đúng môn học (không nhồi "công suất đầu vào / hiệu suất" cho môn xã hội!)
    if q_format == 'TRUE_FALSE':
        if subject == 'HOA_HOC':
            if used_archetypes is not None and slot_index >= 1:
                from app.services.t221_expanded_subject_bank import build_expanded_hoa_hoc

                exp_hh_tf = build_expanded_hoa_hoc(
                    rng, q_format='TRUE_FALSE', bp_badge=bp_badge, slot_index=slot_index, used_archetypes=used_archetypes
                )
                if exp_hh_tf is not None:
                    return exp_hh_tf
            chem_tf = rng.choice(['carb_ag', 'este_tf'])
            if chem_tf == 'carb_ag':
                n_glu = rng.choice([0.05, 0.1, 0.2])
                h_pct = rng.choice([80, 100])
                m_glu = round(n_glu * 180.0, 2)
                m_ag = round(2.0 * n_glu * (h_pct / 100.0) * 108.0, 2)
                m_ag_wrong = round(n_glu * (h_pct / 100.0) * 108.0, 2)
                return {
                    'topic': topic or bp['topicId'],
                    'topicTitleVi': topic_clean,
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'TRUE_FALSE',
                    'examPart': 2,
                    'examPartLabelVi': 'Phần 2 · Đúng / Sai 4 ý',
                    'contextPassageVi': '',
                    'stem': (
                        f'Đun nóng hoàn toàn {m_glu:g} gam glucose ($\\text{{C}}_6\\text{{H}}_{{12}}\\text{{O}}_6$, $M = 180$) '
                        f'với lượng dư dung dịch $\\text{{AgNO}}_3/\\text{{NH}}_3$ (hiệu suất phản ứng đạt {h_pct}%). '
                        'Xét tính Đúng / Sai của 4 nhận định sau:'
                    ),
                    'statements': [
                        {'key': 'a', 'textVi': 'Glucose thuộc nhóm monosaccharide và có khả năng tham gia phản ứng tráng bạc nhờ nhóm aldehyde (-CHO).', 'isTrue': True, 'explanationVi': 'a) Đúng: Glucose dạng mạch hở chứa 1 nhóm -CHO và 5 nhóm -OH.'},
                        {'key': 'b', 'textVi': 'Theo phương trình phản ứng, 1 mol glucose phản ứng tối đa tạo ra 2 mol Ag.', 'isTrue': True, 'explanationVi': 'b) Đúng: Tỉ lệ mol n(glucose) : n(Ag) = 1 : 2.'},
                        {'key': 'c', 'textVi': f"Khối lượng Ag kết tủa thu được sau phản ứng là {f'{m_ag_wrong:.2f}'.replace('.', ',')} gam.", 'isTrue': False, 'explanationVi': f"c) Sai: n(Ag) = 2 × {str(n_glu).replace('.', ',')} × {h_pct}% ⇒ m(Ag) = {f'{m_ag:.2f}'.replace('.', ',')} gam (lỗi quên nhân hệ số 2)."},
                        {'key': 'd', 'textVi': 'Tinh bột và cellulose đều có thể tham gia phản ứng tráng bạc trực tiếp mà không cần thủy phân.', 'isTrue': False, 'explanationVi': 'd) Sai: Tinh bột và cellulose là polysaccharide, cần thủy phân tạo glucose trước.'},
                    ],
                    'solution': {
                        'coreMethodVi': 'Tính số mol glucose, áp dụng tỉ lệ tráng bạc 1 glucose → 2 Ag rồi nhân hiệu suất.',
                        'stepByStepVi': [
                            f'Bước 1: $n(\\text{{glucose}}) = {m_glu:g}/180 = {n_glu:g}\\text{{ mol}}$.',
                            f"Bước 2: $m(\\text{{Ag}}) = 2 \\times {str(n_glu).replace('.', ',')} \\times {h_pct}\\% \\times 108 = {f'{m_ag:.2f}'.replace('.', ',')}\\text{{ gam}}$.",
                        ],
                        'commonMistakeVi': 'Quên hệ số 2 mol Ag/mol glucose hoặc quên nhân hiệu suất.',
                        'howToFixVi': 'Luôn viết sơ đồ tỉ lệ 1 glucose → 2 Ag trước khi thế số.',
                        'keyFormulaVi': '$n(\\text{Ag}) = 2 \\cdot n(\\text{glucose}) \\cdot H$.',
                    },
                }
            n_est = rng.choice([0.1, 0.2, 0.25])
            m_est = round(n_est * 88.0, 2)
            m_salt = round(n_est * 82.0, 2)
            return {
                'topic': topic or bp['topicId'],
                'topicTitleVi': topic_clean,
                'sourceLabelVi': bp_badge,
                'questionFormat': 'TRUE_FALSE',
                'examPart': 2,
                'examPartLabelVi': 'Phần 2 · Đúng / Sai 4 ý',
                'contextPassageVi': '',
                'stem': (
                    f'Đun nóng hoàn toàn {m_est:g} gam ethyl acetate ($\\text{{CH}}_3\\text{{COOC}}_2\\text{{H}}_5$, $M = 88$) '
                    'với dung dịch NaOH vừa đủ, sau phản ứng cô cạn thu được muối khan $\\text{CH}_3\\text{COONa}$ ($M = 82$). '
                    'Xét tính Đúng / Sai của 4 nhận định sau:'
                ),
                'statements': [
                    {'key': 'a', 'textVi': 'Công thức phân tử của ethyl acetate là $\\text{C}_4\\text{H}_8\\text{O}_2$.', 'isTrue': True, 'explanationVi': 'a) Đúng: Ester no, đơn chức, mạch hở có 4 carbon.'},
                    {'key': 'b', 'textVi': f"Số mol ethyl acetate ban đầu tham gia phản ứng là {str(n_est).replace('.', ',')} mol.", 'isTrue': True, 'explanationVi': f"b) Đúng: n = {str(m_est).replace('.', ',')}/88 = {str(n_est).replace('.', ',')} mol."},
                    {'key': 'c', 'textVi': f"Khối lượng muối khan $\\text{{CH}}_3\\text{{COONa}}$ thu được bằng {f'{m_salt + 4.0:.2f}'.replace('.', ',')} gam.", 'isTrue': False, 'explanationVi': f"c) Sai: m(muối) = {str(n_est).replace('.', ',')} × 82 = {f'{m_salt:.2f}'.replace('.', ',')} gam."},
                    {'key': 'd', 'textVi': 'Phản ứng thủy phân ester trong môi trường kiềm (xà phòng hóa) là phản ứng thuận nghịch.', 'isTrue': False, 'explanationVi': 'd) Sai: Phản ứng xà phòng hóa là phản ứng một chiều.'},
                ],
                'solution': {
                    'coreMethodVi': 'Tính $n(\\text{ester}) = m/M$, suy ra $n(\\text{CH}_3\\text{COONa}) = n(\\text{ester})$.',
                    'stepByStepVi': [
                        f'Bước 1: $n = {m_est:g}/88 = {n_est:g}\\text{{ mol}}$.',
                        f"Bước 2: $m(\\text{{CH}}_3\\text{{COONa}}) = {str(n_est).replace('.', ',')} \\times 82 = {f'{m_salt:.2f}'.replace('.', ',')}\\text{{ gam}}$.",
                    ],
                    'commonMistakeVi': 'Nhầm phản ứng xà phòng hóa là thuận nghịch hoặc cộng nhầm khối lượng NaOH.',
                    'howToFixVi': 'Ghi nhớ: thủy phân trong acid thuận nghịch, trong kiềm một chiều.',
                    'keyFormulaVi': '$n(\\text{RCOONa}) = n(\\text{RCOOR}\')$.',
                },
            }

        if subject == 'VAT_LY':
            from app.services.t221_expanded_subject_bank import build_expanded_vat_ly

            exp_vl_tf = build_expanded_vat_ly(
                rng, q_format='TRUE_FALSE', bp_badge=bp_badge, slot_index=slot_index, used_archetypes=used_archetypes
            )
            if exp_vl_tf is not None:
                return exp_vl_tf
            phys_tf = rng.choice(['gas_boyle_tf', 'heat_tf'])
            if phys_tf == 'gas_boyle_tf':
                p1 = rng.choice([1.0, 2.0])
                v1 = rng.choice([6, 8])
                v2 = v1 // 2
                p2 = p1 * 2.0
                return {
                    'topic': topic or bp['topicId'],
                    'topicTitleVi': topic_clean,
                    'sourceLabelVi': bp_badge,
                    'questionFormat': 'TRUE_FALSE',
                    'examPart': 2,
                    'examPartLabelVi': 'Phần 2 · Đúng / Sai 4 ý',
                    'contextPassageVi': '',
                    'stem': (
                        f'Một lượng khí lí tưởng xác định có thể tích ban đầu $V_1 = {v1}\\text{{ L}}$ ở áp suất $p_1 = {p1:g}\\text{{ atm}}$. '
                        f'Người ta nén đẳng nhiệt khối khí đến thể tích $V_2 = {v2}\\text{{ L}}$. '
                        'Xét tính Đúng / Sai của 4 nhận định sau:'
                    ),
                    'statements': [
                        {'key': 'a', 'textVi': 'Trong quá trình đẳng nhiệt của khí lí tưởng, áp suất tỉ lệ nghịch với thể tích ($pV = \\text{hằng số}$).', 'isTrue': True, 'explanationVi': 'a) Đúng: Theo định luật Boyle.'},
                        {'key': 'b', 'textVi': f'Áp suất của khối khí sau khi nén là $p_2 = {p2:g}\\text{{ atm}}$.', 'isTrue': True, 'explanationVi': f'b) Đúng: $p_2 = p_1 V_1 / V_2 = {p1:g} \\times {v1}/{v2} = {p2:g}\\text{{ atm}}$.'},
                        {'key': 'c', 'textVi': f"Nếu tiếp tục nén đẳng nhiệt về thể tích {f'{v2 / 2:g}'.replace('.', ',')} L thì áp suất khí giảm một nửa.", 'isTrue': False, 'explanationVi': 'c) Sai: Thể tích giảm một nửa thì áp suất tăng gấp đôi.'},
                        {'key': 'd', 'textVi': 'Trong quá trình đẳng nhiệt, nhiệt độ tuyệt đối $T$ của khối khí tăng gấp đôi khi thể tích giảm một nửa.', 'isTrue': False, 'explanationVi': 'd) Sai: Quá trình đẳng nhiệt giữ nguyên nhiệt độ $T = \\text{hằng số}$.'},
                    ],
                    'solution': {
                        'coreMethodVi': 'Áp dụng định luật Boyle: $p_1 V_1 = p_2 V_2$ khi $T = \\text{const}$.',
                        'stepByStepVi': [
                            f'Bước 1: Vì nén đẳng nhiệt nên $p_1 V_1 = p_2 V_2$.',
                            f'Bước 2: $p_2 = ({p1:g} \\times {v1}) / {v2} = {p2:g}\\text{{ atm}}$.',
                        ],
                        'commonMistakeVi': 'Nhầm áp suất tỉ lệ thuận với thể tích.',
                        'howToFixVi': 'Ép nhỏ thể tích bình kín thì va chạm phân tử dày hơn nên áp suất tăng.',
                        'keyFormulaVi': '$p_1 V_1 = p_2 V_2$.',
                    },
                }
            m_kg = rng.choice([1, 2])
            q_kj = m_kg * 336
            return {
                'topic': topic or bp['topicId'],
                'topicTitleVi': topic_clean,
                'sourceLabelVi': bp_badge,
                'questionFormat': 'TRUE_FALSE',
                'examPart': 2,
                'examPartLabelVi': 'Phần 2 · Đúng / Sai 4 ý',
                'contextPassageVi': '',
                'stem': (
                    f'Đun nóng {m_kg} kg nước lỏng (nhiệt dung riêng $c = 4200\\text{{ J/(kg·K)}}$) từ $20\\,^\\circ\\text{{C}}$ '
                    'lên đến nhiệt độ sôi $100\\,^\\circ\\text{{C}}$ ở áp suất chuẩn. '
                    'Xét tính Đúng / Sai của 4 nhận định sau:'
                ),
                'statements': [
                    {'key': 'a', 'textVi': 'Độ tăng nhiệt độ của nước là $\\Delta T = 80\\text{ K}$.', 'isTrue': True, 'explanationVi': 'a) Đúng: $\\Delta T = 100 - 20 = 80\\text{ K}$.'},
                    {'key': 'b', 'textVi': f'Nhiệt lượng cần truyền để nước nóng từ $20\\,^\\circ\\text{{C}}$ lên $100\\,^\\circ\\text{{C}}$ là {q_kj} kJ.', 'isTrue': True, 'explanationVi': f'b) Đúng: $Q = {m_kg} \\times 4200 \\times 80 = {q_kj}\\text{{ kJ}}$.'},
                    {'key': 'c', 'textVi': 'Nhiệt độ sôi $100\\,^\\circ\\text{{C}}$ tương ứng với $273\\text{ K}$ trên thang Kelvin.', 'isTrue': False, 'explanationVi': 'c) Sai: $T = 100 + 273 = 373\\text{ K}$.'},
                    {'key': 'd', 'textVi': 'Trong suốt thời gian nước đang sôi ở áp suất chuẩn, nhiệt độ của nước vẫn tiếp tục tăng đều.', 'isTrue': False, 'explanationVi': 'd) Sai: Nhiệt độ không đổi trong quá trình chuyển thể (sôi).'},
                ],
                'solution': {
                    'coreMethodVi': 'Áp dụng công thức $Q = m \\cdot c \\cdot \\Delta t$ và đổi đơn vị J → kJ.',
                    'stepByStepVi': [
                        'Bước 1: $\\Delta T = 100 - 20 = 80\\text{ K}$.',
                        f'Bước 2: $Q = {m_kg} \\times 4200 \\times 80 = {q_kj}\\text{{ kJ}}$.',
                    ],
                    'commonMistakeVi': 'Quên chia 1000 khi đổi J sang kJ hoặc cộng sai 273 K.',
                    'howToFixVi': 'Kiểm tra kỹ đơn vị J / kJ và mốc $0\\,^\\circ\\text{C} = 273\\text{ K}$.',
                    'keyFormulaVi': '$Q = m c \\Delta T$.',
                },
            }

        if subject in {'NGU_VAN', 'LICH_SU', 'DIA_LY', 'GDKT_PL'}:
            base_year = 2020 + rng.randint(1, 5)
            val_a = rng.randint(45, 78)
            val_b = rng.randint(12, 32)
            total_v = val_a + val_b
            return {
                'topic': topic or bp['topicId'],
                'topicTitleVi': topic_clean,
                'sourceLabelVi': bp_badge,
                'questionFormat': 'TRUE_FALSE',
                'examPart': 2,
                'examPartLabelVi': 'Phần 2 · Đúng / Sai 4 ý',
                'contextPassageVi': '',
                'stem': (
                    f'Tư liệu tham khảo về {topic_clean}: '
                    f'Trong báo cáo tổng hợp năm {base_year}, nhóm khảo sát ghi nhận tỉ trọng thành phần chính chiếm {val_a}%, '
                    f'nhóm thành phần bổ trợ đạt {val_b}%, phần còn lại thuộc các nhóm phụ trợ khác ({100 - total_v}%). '
                    f'Dựa vào số liệu trên, xét tính Đúng / Sai của 4 nhận định sau:'
                ),
                'statements': [
                    {'key': 'a', 'textVi': f'Tỉ trọng của nhóm thành phần chính và bổ trợ cộng lại đạt {total_v}%.', 'isTrue': True, 'explanationVi': f'a) Đúng: {val_a}% + {val_b}% = {total_v}%.'},
                    {'key': 'b', 'textVi': f'Nhóm phụ trợ khác chiếm tỉ trọng {100 - total_v + 15}%.', 'isTrue': False, 'explanationVi': f'b) Sai: Phần còn lại chiếm 100% - {total_v}% = {100 - total_v}%.'},
                    {'key': 'c', 'textVi': f'Nhóm thành phần chính cao hơn nhóm bổ trợ {val_a - val_b} điểm phần trăm.', 'isTrue': True, 'explanationVi': f'c) Đúng: {val_a}% - {val_b}% = {val_a - val_b}%.'},
                    {'key': 'd', 'textVi': 'Nhóm thành phần bổ trợ chiếm tỉ trọng cao nhất trong báo cáo.', 'isTrue': False, 'explanationVi': f'd) Sai: Nhóm chính chiếm {val_a}% > {val_b}%.'},
                ],
                'solution': {
                    'coreMethodVi': 'Đối chiếu trực tiếp số liệu phần trăm trong đoạn tư liệu với từng nhận định.',
                    'stepByStepVi': [
                        f'Bước 1: Tổng hai nhóm chính + bổ trợ = {val_a}% + {val_b}% = {total_v}% ⇒ a) Đúng, phần còn lại = {100 - total_v}% ⇒ b) Sai.',
                        f'Bước 2: Hiệu số giữa nhóm chính và bổ trợ là {val_a - val_b}% ⇒ c) Đúng, d) Sai.',
                    ],
                    'commonMistakeVi': 'Đọc lướt số liệu tổng hoặc nhầm lẫn giữa điểm phần trăm và tỉ lệ tương đối.',
                    'howToFixVi': 'Gạch chân rõ từng con số gắn với tên nhóm tương ứng trong tư liệu.',
                    'keyFormulaVi': 'Tổng tỉ trọng cơ cấu = 100%.',
                },
            }

        eff_pct = rng.randint(60, 95)
        in_power = rng.randint(15, 95) * 10
        out_power = int(round(in_power * eff_pct / 100.0))
        loss_power = in_power - out_power
        return {
            'topic': topic or bp['topicId'],
            'topicTitleVi': topic_clean,
            'sourceLabelVi': bp_badge,
            'questionFormat': 'TRUE_FALSE',
            'examPart': 2,
            'examPartLabelVi': 'Phần 2 · Đúng / Sai 4 ý',
            'contextPassageVi': '',
            'stem': (
                f'Trong bài toán cân bằng hệ thống thuộc chủ đề {topic_clean} có tổng đầu vào {in_power} đơn vị, '
                f'phần chuyển hóa hữu ích đạt {eff_pct}%, phần hao hụt chiếm {100 - eff_pct}% tổng đầu vào. '
                'Xét tính Đúng / Sai của 4 mệnh đề sau:'
            ),
            'statements': [
                {'key': 'a', 'textVi': f'Phần giá trị hữu ích thu được bằng {out_power} đơn vị.', 'isTrue': True, 'explanationVi': f'a) Đúng: {in_power} × {eff_pct}% = {out_power}.'},
                {'key': 'b', 'textVi': f'Phần hao hụt bằng {loss_power + 25} đơn vị.', 'isTrue': False, 'explanationVi': f'b) Sai: Phần hao hụt thực tế = {in_power} - {out_power} = {loss_power} đơn vị.'},
                {'key': 'c', 'textVi': f'Tỉ số giữa phần hữu ích và tổng đầu vào bằng {eff_pct / 100:.2f}.', 'isTrue': True, 'explanationVi': f'c) Đúng: {out_power}/{in_power} = {eff_pct / 100:.2f}.'},
                {'key': 'd', 'textVi': 'Nếu giữ nguyên hiệu suất và tăng gấp đôi đầu vào thì lượng hao hụt không đổi.', 'isTrue': False, 'explanationVi': 'd) Sai: Đầu vào tăng gấp đôi với cùng tỷ lệ hao hụt thì lượng hao hụt tăng gấp đôi.'},
            ],
            'solution': {
                'coreMethodVi': 'Tính rõ giá trị hữu ích và phần hao hụt theo tỷ lệ phần trăm.',
                'stepByStepVi': [
                    f'Bước 1: Giá trị hữu ích = {in_power} × {eff_pct}% = {out_power} ⇒ a) Đúng, c) Đúng.',
                    f'Bước 2: Phần hao hụt = {in_power} - {out_power} = {loss_power} ⇒ b) Sai, d) Sai.',
                ],
                'commonMistakeVi': 'Nhầm tỷ lệ phần trăm không đổi với giá trị tuyệt đối không đổi.',
                'howToFixVi': 'Tính cụ thể hai giá trị trước khi kết luận đúng/sai.',
                'keyFormulaVi': 'Hữu ích = H · Toàn phần.',
            },
        }

    # MULTIPLE_CHOICE cho các môn còn lại (xáo trộn A/B/C/D)
    p0 = rng.randint(120, 480)
    r_pct = rng.choice([5, 8, 10, 12])
    cyc = rng.randint(2, 4)
    val_ok = round(p0 * ((1 + r_pct / 100.0) ** cyc), 2)
    val_lin = round(p0 * (1 + (r_pct / 100.0) * cyc), 2)
    val_m1 = round(p0 * ((1 + r_pct / 100.0) ** (cyc - 1)), 2)
    val_p1 = round(p0 * ((1 + r_pct / 100.0) ** (cyc + 1)), 2)
    opts, diags, c_i = _shuffle_mcq_options(
        rng,
        [f'{val_ok:.2f}', f'{val_lin:.2f}', f'{val_m1:.2f}', f'{val_p1:.2f}'],
        [
            f'Chính xác: Sau {cyc} chu kỳ tăng đều {r_pct}%/chu kỳ: {p0} × (1 + {r_pct}%)^{cyc} = {val_ok:.2f}.',
            f'Lỗi cộng gộp tuyến tính {p0} × (1 + {cyc}×{r_pct}%) = {val_lin:.2f}.',
            f'Lỗi tính thiếu 1 chu kỳ (mũ {cyc - 1}).',
            f'Lỗi tính thừa 1 chu kỳ (mũ {cyc + 1}).',
        ],
    )
    return {
        'topic': topic or bp['topicId'],
        'topicTitleVi': topic_clean,
        'sourceLabelVi': bp_badge,
        'questionFormat': 'MULTIPLE_CHOICE',
        'examPart': 1,
        'examPartLabelVi': 'Phần 1 · Chọn 1 đáp án',
        'contextPassageVi': '',
        'stem': f'Trong bài toán thuộc chuyên đề {topic_clean}, một chỉ số có giá trị ban đầu là {p0} và tăng liên tiếp +{r_pct}% sau mỗi giai đoạn. Sau {cyc} giai đoạn liên tiếp, giá trị của chỉ số này đạt mức nào?',
        'options': opts,
        'correctIndex': c_i,
        'optionDiagnosticsVi': diags,
        'solution': {
            'coreMethodVi': 'Áp dụng quy luật tăng trưởng kép S_n = S₀ · (1 + r)^n.',
            'stepByStepVi': [
                f'Bước 1: Giá trị ban đầu S₀ = {p0}, hệ số mỗi giai đoạn q = {1 + r_pct / 100.0:.2f}.',
                f'Bước 2: Sau {cyc} giai đoạn: S = {p0} × ({1 + r_pct / 100.0:.2f})^{cyc} ≈ {val_ok:.2f}.',
            ],
            'commonMistakeVi': 'Nhân tuyến tính n·r thay vì dùng lũy thừa (1 + r)^n.',
            'howToFixVi': 'Mỗi giai đoạn tăng trên nền kết quả giai đoạn trước nên phải nhân lũy thừa.',
            'keyFormulaVi': 'S_n = S₀ · (1 + r)^n.',
        },
    }
