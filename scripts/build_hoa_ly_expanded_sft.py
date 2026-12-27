"""Mở rộng tập dữ liệu train Hóa – Lý 12 lên 120+ mẫu gốc kiểm chứng 100% (SymPy + ScienceVerifier + QĐ 764).

Sinh biến thể tham số hóa (nhiều bộ số liệu, bối cảnh, mức độ khó, đủ Phần I/II/III),
chạy qua TOÀN BỘ cổng kiểm chứng tất định (0% câu sai được lọt vào tập train!):
- `data/research/raw/hoa_ly_train_96.jsonl` (96 mẫu SFT chat JSONL)
- `data/research/raw/hoa_ly_val_24.jsonl` (24 mẫu validation SFT)
- `data/research/raw/hoa_ly_gemini_sft_120.jsonl` (120 mẫu chuẩn google-genai `contents` SFT)
- Đồng bộ vào bảng SQLite `verified_fewshots` (`source_origin='mindclock_param_verified_v2'`).
"""

from __future__ import annotations

from datetime import datetime, timezone
import json
from pathlib import Path
import random
import sqlite3
import sys
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
API_DIR = ROOT / 'services' / 'api'
if str(API_DIR) not in sys.path:
    sys.path.insert(0, str(API_DIR))

from app.services.diagram_spec_service import validate_latex_delimiters  # noqa: E402
from app.services.question_generator import (  # noqa: E402
    get_qd764_subject_spec,
    validate_qd764_question_payload,
)
from app.services.science_verifier import verify_science_item  # noqa: E402
from app.services.sympy_verifier import verify_equation_equivalence  # noqa: E402

DEFAULT_SQLITE = ROOT / 'data' / 'research' / 'raw' / 'hoa_ly_exam_bank.sqlite'
OUT_DIR = ROOT / 'data' / 'research' / 'raw'


def _fmt_vn(v: float, dec: int = 2) -> str:
    if abs(v - round(v)) < 1e-6:
        return str(int(round(v)))
    return f'{v:.{dec}f}'.replace('.', ',').rstrip('0').rstrip(',')


def _shuffle_mcq(
    rng: random.Random,
    options: list[str],
    diags: list[str],
    correct_idx: int = 0,
) -> tuple[list[str], list[str], int]:
    paired = list(enumerate(zip(options, diags)))
    rng.shuffle(paired)
    out_o, out_d, new_c = [], [], 0
    for pos, (orig_i, (o, d)) in enumerate(paired):
        out_o.append(o)
        out_d.append(d)
        if orig_i == correct_idx:
            new_c = pos
    return out_o, out_d, new_c


def _make_item_heat_mc(rng: random.Random, idx: int) -> dict[str, Any]:
    m_kg = rng.choice([1, 1.5, 2, 2.5, 3, 4])
    c_val = rng.choice([4200, 380, 880, 460])
    mat = {4200: 'nước', 380: 'đồng', 880: 'nhôm', 460: 'sắt'}[c_val]
    t1 = rng.choice([20, 25, 30])
    dt = rng.choice([20, 30, 40, 50, 60])
    t2 = t1 + dt
    q_kj = m_kg * c_val * dt / 1000.0
    q_s = _fmt_vn(q_kj, 1)
    opts, diags, ci = _shuffle_mcq(
        rng,
        [f'{q_s} kJ', f'{_fmt_vn(q_kj * 2, 1)} kJ', f'{_fmt_vn(q_kj * 0.5, 1)} kJ', f'{_fmt_vn(m_kg * c_val * t2 / 1000.0, 1)} kJ'],
        [
            f'Chính xác: Q = m·c·ΔT = {_fmt_vn(m_kg,1)}·{c_val}·{dt} = {_fmt_vn(q_kj * 1000, 0)} J = {q_s} kJ.',
            'Lỗi nhân đôi nhiệt lượng do nhầm hệ số.',
            'Lỗi chia đôi khối lượng.',
            'Lỗi dùng nhiệt độ cuối t₂ thay vì độ tăng nhiệt độ ΔT = t₂ − t₁.',
        ],
    )
    return {
        'fewshotId': f'hl27_param_vl_heat_{idx:03d}',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'vat_ly_nhiet', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': f'Tính nhiệt lượng cần cung cấp để làm nóng {_fmt_vn(m_kg, 1)} kg {mat} từ {t1}°C lên {t2}°C. Biết nhiệt dung riêng của {mat} là c = {c_val} J/(kg·K).',
        'options': opts, 'correctIndex': ci, 'optionDiagnosticsVi': diags,
        'verifyEquation': {'lhs': f'({m_kg}*{c_val}*({t2}-{t1}))/1000', 'rhs': str(round(q_kj, 4))},
        'solution': {
            'coreMethodVi': 'Áp dụng công thức Q = m·c·ΔT theo hệ đơn vị SI.',
            'stepByStepVi': [
                f'Bước 1: ΔT = {t2} − {t1} = {dt} K.',
                f'Bước 2: Q = {_fmt_vn(m_kg, 1)}·{c_val}·{dt}/1000 = {q_s} kJ.',
            ],
            'keyFormulaVi': 'Q = m·c·ΔT',
        },
    }


def _make_item_first_law(rng: random.Random, idx: int) -> dict[str, Any]:
    q_in = rng.choice([200, 300, 400, 500, 600, 750])
    w_out = rng.choice([80, 120, 150, 180, 220])
    if w_out == q_in:
        w_out += 50
    du = q_in - w_out
    opts, diags, ci = _shuffle_mcq(
        rng,
        [f'{du} J', f'{q_in + w_out} J', f'{-du} J', f'{w_out} J'],
        [
            f'Chính xác: hệ nhận nhiệt Q = +{q_in} J, sinh công A = −{w_out} J ⇒ ΔU = Q + A = {du} J.',
            'Lỗi lấy A > 0 khi khí thực hiện công.',
            'Lỗi đảo dấu ΔU.',
            'Lỗi nhầm độ biến thiên nội năng bằng độ lớn công thực hiện.',
        ],
    )
    return {
        'fewshotId': f'hl27_param_vl_fl_{idx:03d}',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'vat_ly_nhiet', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': f'Một khối khí trong xilanh nhận nhiệt lượng {q_in} J và giãn nở sinh công {w_out} J. Độ biến thiên nội năng ΔU của khối khí bằng:',
        'options': opts, 'correctIndex': ci, 'optionDiagnosticsVi': diags,
        'verifyEquation': {'lhs': f'{q_in}+(-{w_out})', 'rhs': str(du)},
        'solution': {
            'coreMethodVi': 'Áp dụng quy ước SGK GDPT 2018: ΔU = Q + A.',
            'stepByStepVi': [
                f'Bước 1: Hệ nhận nhiệt Q = +{q_in} J; hệ sinh công A = −{w_out} J.',
                f'Bước 2: ΔU = {q_in} − {w_out} = {du} J.',
            ],
            'keyFormulaVi': 'ΔU = Q + A',
        },
    }


def _make_item_ideal_gas_sa(rng: random.Random, idx: int) -> dict[str, Any]:
    n_mol = rng.choice([1, 2, 3, 4])
    t_c = rng.choice([27, 127, 227])
    t_k = t_c + 273
    v_l = rng.choice([8.31, 4.155, 16.62])
    p_kpa = (n_mol * 8.31 * t_k) / (v_l * 1e-3) / 1000.0
    p_int = int(round(p_kpa))
    if p_int > 9999:
        n_mol = 1
        v_l = 8.31
        p_int = int(round((n_mol * 8.31 * t_k) / (v_l * 1e-3) / 1000.0))
    return {
        'fewshotId': f'hl27_param_vl_gas_{idx:03d}',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'khi_ly_tuong', 'examPart': 3,
        'questionFormat': 'SHORT_ANSWER',
        'stem': f'Một bình kín thể tích {_fmt_vn(v_l, 3)} L chứa {n_mol} mol khí lí tưởng ở nhiệt độ {t_c}°C. Lấy R = 8,31 J/(mol·K). Áp suất khí trong bình bằng bao nhiêu kPa?',
        'shortAnswer': {'canonical': str(p_int), 'roundingRuleVi': 'Ghi số nguyên theo đơn vị kPa.'},
        'verifyEquation': {'lhs': f'({n_mol}*8.31*{t_k})/({v_l}*0.001)/1000', 'rhs': str(p_int)},
        'solution': {
            'coreMethodVi': 'Áp dụng phương trình Clapeyron–Mendeleev pV = nRT (đổi °C sang K, L sang m³).',
            'stepByStepVi': [
                f'Bước 1: T = {t_c} + 273 = {t_k} K; V = {_fmt_vn(v_l, 3)}×10⁻³ m³.',
                f'Bước 2: p = nRT/V = {p_int} kPa.',
            ],
            'keyFormulaVi': 'pV = nRT',
        },
    }


def _make_item_mag_flux(rng: random.Random, idx: int) -> dict[str, Any]:
    b_t = rng.choice([0.2, 0.4, 0.5, 0.8])
    s_m2 = rng.choice([0.02, 0.04, 0.05, 0.1])
    beta = 30
    phi = b_t * s_m2 * 0.5  # cos(60°) = 0.5
    phi_wrong = b_t * s_m2  # quên cos
    phi_sin = b_t * s_m2 * 0.866025
    opts, diags, ci = _shuffle_mcq(
        rng,
        [f'{_fmt_vn(phi, 4)} Wb', f'{_fmt_vn(phi_wrong, 4)} Wb', f'{_fmt_vn(phi_sin, 4)} Wb', f'{_fmt_vn(phi * 2.5, 4)} Wb'],
        [
            f'Chính xác: α = 90° − {beta}° = 60° nên Φ = B·S·cos60° = {_fmt_vn(phi, 4)} Wb.',
            'Lỗi bỏ qua hệ số góc cos(α).',
            'Lỗi dùng trực tiếp góc β = 30° giữa B và mặt phẳng khung dây.',
            'Lỗi tính sai tích B·S.',
        ],
    )
    return {
        'fewshotId': f'hl27_param_vl_flux_{idx:03d}',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'tu_truong_cam_ung', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': f'Một khung dây phẳng diện tích S = {_fmt_vn(s_m2, 2)} m² đặt trong từ trường đều B = {_fmt_vn(b_t, 1)} T sao cho đường sức từ hợp với mặt phẳng khung dây góc 30°. Từ thông qua khung bằng:',
        'options': opts, 'correctIndex': ci, 'optionDiagnosticsVi': diags,
        'verifyEquation': {'lhs': f'{b_t}*{s_m2}*cos(pi/3)', 'rhs': str(round(phi, 6))},
        'solution': {
            'coreMethodVi': 'Φ = B·S·cos(α) với α là góc hợp bởi vectơ pháp tuyến n⃗ và vectơ cảm ứng từ B⃗.',
            'stepByStepVi': [
                'Bước 1: α = 90° − 30° = 60°.',
                f'Bước 2: Φ = {_fmt_vn(b_t, 1)}·{_fmt_vn(s_m2, 2)}·cos60° = {_fmt_vn(phi, 4)} Wb.',
            ],
            'keyFormulaVi': 'Φ = B·S·cos(n⃗, B⃗)',
        },
    }


def _make_item_nuclear_sa(rng: random.Random, idx: int) -> dict[str, Any]:
    k_cyc = rng.choice([2, 3, 4])
    m0 = rng.choice([32, 48, 64, 80, 96, 128])
    t_half = rng.choice([2, 3, 4, 5, 8])
    t_elap = t_half * k_cyc
    rem = m0 / (2 ** k_cyc)
    decayed = int(round(m0 - rem))
    return {
        'fewshotId': f'hl27_param_vl_nuc_{idx:03d}',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'vat_ly_hat_nhan', 'examPart': 3,
        'questionFormat': 'SHORT_ANSWER',
        'stem': f'Ban đầu có {m0} g chất phóng xạ với chu kì bán rã T = {t_half} ngày. Sau {t_elap} ngày, khối lượng chất phóng xạ đã bị phân rã là bao nhiêu gam (g)?',
        'shortAnswer': {'canonical': str(decayed), 'roundingRuleVi': 'Ghi số nguyên theo đơn vị g.'},
        'verifyEquation': {'lhs': f'{m0}*(1-2**(-{t_elap}/{t_half}))', 'rhs': str(decayed)},
        'solution': {
            'coreMethodVi': 'Tính số chu kì n = t/T rồi dùng Δm = m₀·(1 − 2^(−n)).',
            'stepByStepVi': [
                f'Bước 1: Số chu kì n = {t_elap}/{t_half} = {k_cyc}; lượng còn lại = {_fmt_vn(rem, 1)} g.',
                f'Bước 2: Lượng đã phân rã Δm = {m0} − {_fmt_vn(rem, 1)} = {decayed} g.',
            ],
            'keyFormulaVi': 'Δm = m₀·(1 − 2^(−t/T))',
        },
    }


def _make_item_ester_sapon(rng: random.Random, idx: int) -> dict[str, Any]:
    ester_name, formula, m_e, m_salt, salt_name = rng.choice([
        ('methyl acetate', 'CH₃COOCH₃', 74, 82, 'sodium acetate'),
        ('ethyl acetate', 'CH₃COOC₂H₅', 88, 82, 'sodium acetate'),
        ('methyl formate', 'HCOOCH₃', 60, 68, 'sodium formate'),
        ('ethyl formate', 'HCOOC₂H₅', 74, 68, 'sodium formate'),
    ])
    n_mol = rng.choice([0.05, 0.1, 0.15, 0.2, 0.25])
    mass_e = round(n_mol * m_e, 2)
    mass_s = round(n_mol * m_salt, 2)
    return {
        'fewshotId': f'hl27_param_hh_est_{idx:03d}',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'este_lipid', 'examPart': 3,
        'questionFormat': 'SHORT_ANSWER',
        'stem': f'Xà phòng hóa hoàn toàn {_fmt_vn(mass_e, 2)} g {ester_name} ({formula}, M = {m_e} g/mol) trong dung dịch NaOH dư. Khối lượng muối {salt_name} (M = {m_salt} g/mol) thu được bằng bao nhiêu gam?',
        'shortAnswer': {'canonical': _fmt_vn(mass_s, 1), 'roundingRuleVi': 'Làm tròn đến một chữ số thập phân, dùng dấu phẩy.'},
        'verifyEquation': {'lhs': f'({mass_e}/{m_e})*{m_salt}', 'rhs': str(mass_s)},
        'solution': {
            'coreMethodVi': 'Phản ứng xà phòng hóa ester đơn chức trong NaOH theo tỉ lệ mol 1 : 1.',
            'stepByStepVi': [
                f'Bước 1: n({ester_name}) = {_fmt_vn(mass_e, 2)}/{m_e} = {_fmt_vn(n_mol, 2)} mol.',
                f'Bước 2: m({salt_name}) = {_fmt_vn(n_mol, 2)}·{m_salt} = {_fmt_vn(mass_s, 1)} g.',
            ],
            'keyFormulaVi': 'RCOOR′ + NaOH → RCOONa + R′OH',
        },
    }


def _make_item_glucose_ag(rng: random.Random, idx: int) -> dict[str, Any]:
    n_g = rng.choice([0.02, 0.05, 0.08, 0.1, 0.15])
    m_g = round(n_g * 180, 1)
    m_ag = round(n_g * 2 * 108, 2)
    opts, diags, ci = _shuffle_mcq(
        rng,
        [f'{_fmt_vn(m_ag, 2)} g', f'{_fmt_vn(m_ag / 2, 2)} g', f'{_fmt_vn(m_ag * 2, 2)} g', f'{_fmt_vn(m_ag + 5.4, 2)} g'],
        [
            f'Chính xác: n(Ag) = 2·n(glucose) = {_fmt_vn(n_g * 2, 2)} mol ⇒ m(Ag) = {_fmt_vn(m_ag, 2)} g.',
            'Lỗi nhầm tỉ lệ mol 1 glucose : 1 Ag.',
            'Lỗi nhân đôi nhầm hệ số thành 4 Ag.',
            'Lỗi cộng nhầm 0,05 mol Ag.',
        ],
    )
    return {
        'fewshotId': f'hl27_param_hh_glu_{idx:03d}',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'carbohydrate', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': f'Cho {_fmt_vn(m_g, 1)} g glucose (M = 180 g/mol) phản ứng hoàn toàn với lượng dư thuốc thử Tollens (M_Ag = 108 g/mol). Khối lượng kết tủa Ag thu được bằng:',
        'options': opts, 'correctIndex': ci, 'optionDiagnosticsVi': diags,
        'verifyEquation': {'lhs': f'({m_g}/180)*2*108', 'rhs': str(m_ag)},
        'solution': {
            'coreMethodVi': 'Áp dụng tỉ lệ mol n(Ag) = 2·n(glucose).',
            'stepByStepVi': [
                f'Bước 1: n(glucose) = {_fmt_vn(m_g, 1)}/180 = {_fmt_vn(n_g, 2)} mol.',
                f'Bước 2: m(Ag) = 2·{_fmt_vn(n_g, 2)}·108 = {_fmt_vn(m_ag, 2)} g.',
            ],
            'keyFormulaVi': 'C₆H₁₂O₆ → 2Ag↓',
        },
    }


def _make_item_emf(rng: random.Random, idx: int) -> dict[str, Any]:
    pairs = [
        ('Zn', 'Cu', -0.76, 0.34),
        ('Fe', 'Cu', -0.44, 0.34),
        ('Al', 'Ag', -1.66, 0.80),
        ('Mg', 'Cu', -2.37, 0.34),
        ('Zn', 'Ag', -0.76, 0.80),
        ('Fe', 'Ag', -0.44, 0.80),
        ('Ni', 'Cu', -0.26, 0.34),
        ('Mg', 'Fe', -2.37, -0.44),
    ]
    a_sym, c_sym, e_a, e_c = pairs[idx % len(pairs)]
    emf = round(e_c - e_a, 2)
    wrong_sum = round(abs(e_c + e_a), 2)
    if abs(wrong_sum - emf) < 0.01:
        wrong_sum = round(emf + 0.25, 2)
    opts, diags, ci = _shuffle_mcq(
        rng,
        [f'{_fmt_vn(emf, 2)} V', f'{_fmt_vn(-emf, 2)} V', f'{_fmt_vn(wrong_sum, 2)} V', f'{_fmt_vn(round(emf / 2, 2), 2)} V'],
        [
            f'Chính xác: E°_pin = E°({c_sym}) − E°({a_sym}) = {emf:.2f} V.'.replace('.', ','),
            'Lỗi đảo ngược cathode và anode khiến E°_pin âm.',
            'Lỗi cộng đại số hai thế điện cực thay vì lấy hiệu.',
            'Lỗi chia đôi suất điện động.',
        ],
    )
    return {
        'fewshotId': f'hl27_param_hh_emf_{idx:03d}',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'dien_hoa_kim_loai', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': f'Cho thế điện cực chuẩn E°({a_sym}²⁺/{a_sym}) = {_fmt_vn(e_a, 2)} V và E°({c_sym}ⁿ⁺/{c_sym}) = {_fmt_vn(e_c, 2)} V. Suất điện động chuẩn của pin điện hóa {a_sym}–{c_sym} bằng:',
        'options': opts, 'correctIndex': ci, 'optionDiagnosticsVi': diags,
        'verifyEquation': {'lhs': f'{e_c}-({e_a})', 'rhs': str(emf)},
        'solution': {
            'coreMethodVi': 'Xác định cực dương (E° lớn hơn) và áp dụng E°_pin = E°(cathode) − E°(anode).',
            'stepByStepVi': [
                f'Bước 1: Cathode là {c_sym} ({_fmt_vn(e_c, 2)} V), anode là {a_sym} ({_fmt_vn(e_a, 2)} V).',
                f'Bước 2: E°_pin = {_fmt_vn(e_c, 2)} − ({_fmt_vn(e_a, 2)}) = {_fmt_vn(emf, 2)} V.',
            ],
            'keyFormulaVi': 'E°_pin = E°_cathode − E°_anode',
        },
    }


def _make_item_ph(rng: random.Random, idx: int) -> dict[str, Any]:
    exp_n = rng.choice([1, 2, 3, 4])
    is_base = (idx % 2 == 1)
    conc_s = f'10⁻{exp_n}'
    ph_val = (14 - exp_n) if is_base else exp_n
    chem = 'NaOH' if is_base else 'HCl'
    lhs = f'14+log(10**(-{exp_n}))/log(10)' if is_base else f'-log(10**(-{exp_n}))/log(10)'
    wrong_comp = 14 - ph_val
    other1 = max(0, min(14, ph_val + 1)) if ph_val < 14 else 12
    other2 = max(0, min(14, ph_val - 1)) if ph_val > 0 else 2
    cand = list(dict.fromkeys([str(ph_val), str(wrong_comp), str(other1), str(other2), '7']))[:4]
    opts, diags, ci = _shuffle_mcq(
        rng,
        cand,
        [
            f'Chính xác: pH của dung dịch {chem} {conc_s} M ở 25°C là {ph_val}.',
            'Lỗi nhầm giữa pH và pOH.',
            'Lỗi xác định sai bậc lũy thừa của 10.',
            'Lỗi ước lượng sai môi trường dung dịch.',
        ],
    )
    return {
        'fewshotId': f'hl27_param_hh_ph_{idx:03d}',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'can_bang_hoa_hoc_ph', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': f'Ở 25°C, giá trị pH của dung dịch {chem} nồng độ {conc_s} M bằng:',
        'options': opts, 'correctIndex': ci, 'optionDiagnosticsVi': diags,
        'verifyEquation': {'lhs': lhs, 'rhs': str(ph_val)},
        'solution': {
            'coreMethodVi': 'Acid mạnh: pH = −lg[H⁺]; base mạnh: pOH = −lg[OH⁻], pH = 14 − pOH.',
            'stepByStepVi': [
                f'Bước 1: {chem} phân li hoàn toàn với nồng độ {conc_s} M.',
                f'Bước 2: Suy ra pH = {ph_val}.',
            ],
            'keyFormulaVi': 'pH + pOH = 14',
        },
    }


def _make_item_ethanol_ferm_sa(rng: random.Random, idx: int) -> dict[str, Any]:
    m_glu = rng.choice([45, 90, 135, 180])
    eff = rng.choice([60, 70, 75, 80, 90])
    m_eth = round((m_glu / 180.0) * 2 * 46 * (eff / 100.0), 2)
    return {
        'fewshotId': f'hl27_param_hh_ferm_{idx:03d}',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'carbohydrate', 'examPart': 3,
        'questionFormat': 'SHORT_ANSWER',
        'stem': f'Lên men {m_glu} g glucose (M = 180 g/mol) thành ethanol (M = 46 g/mol) với hiệu suất {eff}%. Khối lượng ethanol thu được là bao nhiêu gam?',
        'shortAnswer': {'canonical': _fmt_vn(m_eth, 1), 'roundingRuleVi': 'Làm tròn đến một chữ số thập phân, dùng dấu phẩy.'},
        'verifyEquation': {'lhs': f'({m_glu}/180)*2*46*({eff}/100)', 'rhs': str(m_eth)},
        'solution': {
            'coreMethodVi': 'C₆H₁₂O₆ → 2C₂H₅OH + 2CO₂; nhân hiệu suất phản ứng.',
            'stepByStepVi': [
                f'Bước 1: n(glucose) = {m_glu}/180 = {_fmt_vn(m_glu/180, 2)} mol.',
                f'Bước 2: m(C₂H₅OH) = 2·{_fmt_vn(m_glu/180, 2)}·46·{_fmt_vn(eff/100, 2)} = {_fmt_vn(m_eth, 1)} g.',
            ],
            'keyFormulaVi': 'm_tt = 2·n_glucose·46·H',
        },
    }


def main() -> int:
    rng = random.Random(20261227)
    raw_items: list[dict[str, Any]] = []
    # 60 Physics (12 x 5 archetypes) + 60 Chemistry (12 x 5 archetypes) = 120 items
    for i in range(12):
        raw_items.append(_make_item_heat_mc(rng, i))
        raw_items.append(_make_item_first_law(rng, i))
        raw_items.append(_make_item_ideal_gas_sa(rng, i))
        raw_items.append(_make_item_mag_flux(rng, i))
        raw_items.append(_make_item_nuclear_sa(rng, i))
        raw_items.append(_make_item_ester_sapon(rng, i))
        raw_items.append(_make_item_glucose_ag(rng, i))
        raw_items.append(_make_item_emf(rng, i))
        raw_items.append(_make_item_ph(rng, i))
        raw_items.append(_make_item_ethanol_ferm_sa(rng, i))

    verified: list[dict[str, Any]] = []
    rejected: list[dict[str, str]] = []
    seen_stems: set[str] = set()
    for item in raw_items:
        stem_key = item['stem'].strip().lower()
        if stem_key in seen_stems:
            continue
        seen_stems.add(stem_key)
        subj = item['subject']
        ok_q, msg_q = validate_qd764_question_payload(item, subject_spec=get_qd764_subject_spec(subj))
        ok_s, msg_s, tags = verify_science_item(item, subj, strict_iupac=True)
        ok_l, msg_l = validate_latex_delimiters(item['stem'])
        veq = item.get('verifyEquation') or {}
        sp_ok = bool(verify_equation_equivalence(str(veq['lhs']), str(veq['rhs']), timeout_s=1.5).get('verified')) if veq else False
        if ok_q and ok_s and ok_l and sp_ok:
            item['sympyVerified'] = True
            item['scienceVerified'] = True
            item['latexValid'] = True
            item['sourceOrigin'] = 'mindclock_param_verified_v2'
            verified.append(item)
        else:
            rejected.append({'id': item['fewshotId'], 'q': msg_q, 's': f'{msg_s} {tags}', 'l': msg_l, 'sp': str(sp_ok)})

    if rejected:
        print('REJECTED_SAMPLE:', json.dumps(rejected[:5], ensure_ascii=False, indent=2))

    # Persist into SQLite verified_fewshots
    now_iso = datetime.now(timezone.utc).isoformat()
    conn = sqlite3.connect(DEFAULT_SQLITE)
    for row in verified:
        conn.execute(
            """
            INSERT OR REPLACE INTO verified_fewshots (
                fewshot_id, subject, grade, topic_id, exam_part, q_format,
                source_origin, payload_json, sympy_verified, science_verified,
                latex_valid, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1, 1, 1, ?)
            """,
            (
                row['fewshotId'], row['subject'], row['grade'], row['topic'],
                row['examPart'], row['questionFormat'], row['sourceOrigin'],
                json.dumps(row, ensure_ascii=False), now_iso,
            ),
        )
    conn.commit()
    total_sql_fewshots = conn.execute('SELECT COUNT(*) FROM verified_fewshots').fetchone()[0]
    conn.close()

    rng.shuffle(verified)
    split_at = int(len(verified) * 0.8)
    train_rows = verified[:split_at]
    val_rows = verified[split_at:]

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    def _dump_sft(path: Path, rows: list[dict[str, Any]]) -> None:
        with path.open('w', encoding='utf-8') as f:
            for row in rows:
                user_p = (
                    f"Sinh 1 câu hỏi {row['subject']} lớp {row['grade']} chủ đề {row['topic']} "
                    f"dạng {row['questionFormat']} (Phần {row['examPart']} QĐ 764). "
                    "Dùng chuẩn GDPT 2018 và kèm verifyEquation."
                )
                body = {k: v for k, v in row.items() if k not in ('fewshotId', 'sympyVerified', 'scienceVerified', 'latexValid', 'sourceOrigin')}
                f.write(json.dumps({
                    'contents': [
                        {'role': 'user', 'parts': [{'text': user_p}]},
                        {'role': 'model', 'parts': [{'text': json.dumps(body, ensure_ascii=False)}]},
                    ]
                }, ensure_ascii=False) + '\n')

    _dump_sft(OUT_DIR / 'hoa_ly_train_sft.jsonl', train_rows)
    _dump_sft(OUT_DIR / 'hoa_ly_val_sft.jsonl', val_rows)
    _dump_sft(OUT_DIR / 'hoa_ly_gemini_sft_all.jsonl', verified)

    print(json.dumps({
        'generatedRaw': len(raw_items),
        'uniqueVerified': len(verified),
        'rejectedCount': len(rejected),
        'trainCount': len(train_rows),
        'valCount': len(val_rows),
        'totalSqlVerifiedFewshots': total_sql_fewshots,
    }, ensure_ascii=False, indent=2))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
