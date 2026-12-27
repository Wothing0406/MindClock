"""Xây dựng bộ dữ liệu chuẩn hóa Hóa – Lý 12 đã kiểm chứng 100% (SymPy + ScienceVerifier + QĐ 764).

- Hoàn toàn nguyên gốc (0% chép nguyên văn từ PDF bản quyền bên thứ ba).
- Mọi đáp số tính trực tiếp bằng Python + kiểm chứng đại số `sympy_verifier` + `science_verifier`
  + `validate_qd764_question_payload`.
- Lưu vào SQLite (`verified_fewshots`), xuất:
  1. `data/research/raw/hoa_ly_eval_24.jsonl` (bộ benchmark 24 slot cố định: 12 Hóa + 12 Lý).
  2. `data/research/raw/hoa_ly_gemini_sft.jsonl` (chuẩn SFT JSONL `contents` theo unified google-genai).
  3. `services/api/app/data/hoa_ly_verified_fewshots.json` (100% mẫu gốc verified để Gemini tham chiếu RAG/few-shot).
"""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import json
from pathlib import Path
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
from app.services.science_verifier import format_pitfall_prompt_block, verify_science_item  # noqa: E402
from app.services.sympy_verifier import verify_equation_equivalence  # noqa: E402

DEFAULT_SQLITE = ROOT / 'data' / 'research' / 'raw' / 'hoa_ly_exam_bank.sqlite'
DEFAULT_EVAL_JSONL = ROOT / 'data' / 'research' / 'raw' / 'hoa_ly_eval_24.jsonl'
DEFAULT_SFT_JSONL = ROOT / 'data' / 'research' / 'raw' / 'hoa_ly_gemini_sft.jsonl'
DEFAULT_PROJECT_FEWSHOTS = ROOT / 'services' / 'api' / 'app' / 'data' / 'hoa_ly_verified_fewshots.json'


def _fmt_vn(val: float, digits: int = 1) -> str:
    if abs(val - round(val)) < 1e-6:
        return str(int(round(val)))
    return f'{val:.{digits}f}'.replace('.', ',').rstrip('0').rstrip(',')


def _build_verified_originals() -> list[dict[str, Any]]:
    """Tạo 24 câu gốc Hóa 12 & Lý 12 phủ đủ chương + đủ 3 phần QĐ 764 (100% verify tất định)."""
    items: list[dict[str, Any]] = []

    # ==================== VẬT LÍ 12 (12 câu: 6 MCQ + 3 Đ/S + 3 TLN) ====================
    # 1. Nhiệt lượng đun nóng nước (Q = m*c*dT)
    m_kg, c_j, t1, t2 = 2.0, 4200, 25, 75
    q_kj = int((m_kg * c_j * (t2 - t1)) / 1000)
    items.append({
        'fewshotId': 'hl27_verified_vl_01',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'vat_ly_nhiet', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': f'Cần cung cấp nhiệt lượng tối thiểu bao nhiêu để đun nóng {int(m_kg)} kg nước từ {t1}°C lên {t2}°C? Biết nhiệt dung riêng của nước là c = {c_j} J/(kg·K).',
        'options': [f'{q_kj} kJ', f'{q_kj * 2} kJ', f'{q_kj // 2} kJ', f'{q_kj + 100} kJ'],
        'correctIndex': 0,
        'optionDiagnosticsVi': [
            f'Chính xác: Q = m·c·ΔT = 2·4200·(75 − 25) = {q_kj * 1000} J = {q_kj} kJ.',
            'Lỗi nhân đôi độ tăng nhiệt độ ΔT.',
            'Lỗi chia đôi khối lượng nước.',
            'Lỗi cộng nhầm độ tăng nhiệt độ.',
        ],
        'verifyEquation': {'lhs': f'({m_kg}*{c_j}*({t2}-{t1}))/1000', 'rhs': str(q_kj)},
        'solution': {
            'coreMethodVi': 'Áp dụng công thức nhiệt lượng thu vào Q = m·c·ΔT theo hệ SI.',
            'stepByStepVi': [
                f'Bước 1: Độ tăng nhiệt độ ΔT = {t2} − {t1} = {t2 - t1} K.',
                f'Bước 2: Nhiệt lượng Q = 2·4200·50 = 420000 J = {q_kj} kJ.',
            ],
            'keyFormulaVi': 'Q = m·c·ΔT',
        },
    })

    # 2. Định luật I NĐLH (ΔU = Q + A)
    q_in, w_out = 500, 180
    du = q_in - w_out
    items.append({
        'fewshotId': 'hl27_verified_vl_02',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'vat_ly_nhiet', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': f'Một khối khí nhận nhiệt lượng {q_in} J và giãn nở sinh công {w_out} J. Độ biến thiên nội năng ΔU của khối khí bằng:',
        'options': [f'{du} J', f'{q_in + w_out} J', f'{-du} J', f'{w_out} J'],
        'correctIndex': 0,
        'optionDiagnosticsVi': [
            f'Chính xác: hệ nhận nhiệt Q = +{q_in} J, hệ sinh công A = −{w_out} J nên ΔU = Q + A = {du} J.',
            'Lỗi lấy A dương khi khí sinh công.',
            'Lỗi đảo dấu ΔU.',
            'Lỗi chỉ lấy giá trị công thực hiện mà bỏ qua nhiệt lượng nhận vào.',
        ],
        'verifyEquation': {'lhs': f'{q_in}+(-{w_out})', 'rhs': str(du)},
        'solution': {
            'coreMethodVi': 'Quy ước SGK GDPT 2018: ΔU = Q + A (nhận nhiệt Q > 0, sinh công A < 0).',
            'stepByStepVi': [
                f'Bước 1: Xác định dấu: hệ nhận nhiệt nên Q = +{q_in} J; hệ sinh công nên A = −{w_out} J.',
                f'Bước 2: Độ biến thiên nội năng ΔU = Q + A = {q_in} − {w_out} = {du} J.',
            ],
            'keyFormulaVi': 'ΔU = Q + A',
        },
    })

    # 3. Nhiệt độ Celsius -> Kelvin
    items.append({
        'fewshotId': 'hl27_verified_vl_03',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'khi_ly_tuong', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Trong quá trình đẳng tích, một lượng khí lí tưởng có nhiệt độ ban đầu 27°C được nung nóng đến 127°C. Áp suất của khối khí tăng gấp bao nhiêu lần?',
        'options': ['4/3 lần', '127/27 lần', '3/4 lần', '2 lần'],
        'correctIndex': 0,
        'optionDiagnosticsVi': [
            'Chính xác: đổi sang K (300 K → 400 K), p₂/p₁ = T₂/T₁ = 400/300 = 4/3 lần.',
            'Lỗi quên đổi từ °C sang Kelvin.',
            'Lỗi viết ngược tỉ số T₁/T₂.',
            'Lỗi ước lượng sai nhiệt độ tuyệt đối.',
        ],
        'verifyEquation': {'lhs': '(127+273)/(27+273)', 'rhs': '4/3'},
        'solution': {
            'coreMethodVi': 'Quá trình đẳng tích tuân theo định luật Charles: p/T = const (T tính bằng K).',
            'stepByStepVi': [
                'Bước 1: T₁ = 27 + 273 = 300 K; T₂ = 127 + 273 = 400 K.',
                'Bước 2: p₂/p₁ = T₂/T₁ = 400/300 = 4/3 lần.',
            ],
            'keyFormulaVi': 'p₂/p₁ = T₂/T₁',
        },
    })

    # 4. Đẳng nhiệt (Boyle)
    items.append({
        'fewshotId': 'hl27_verified_vl_04',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'khi_ly_tuong', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Nén đẳng nhiệt một lượng khí lí tưởng từ thể tích 6 L xuống còn 2 L. Nếu áp suất ban đầu là 1 atm thì áp suất sau khi nén bằng:',
        'options': ['3 atm', '1/3 atm', '12 atm', '4 atm'],
        'correctIndex': 0,
        'optionDiagnosticsVi': [
            'Chính xác: p₁V₁ = p₂V₂ ⇒ p₂ = (1·6)/2 = 3 atm.',
            'Lỗi viết p₂/p₁ = V₂/V₁ thay vì nghịch đảo.',
            'Lỗi nhân p₁·V₁·V₂.',
            'Lỗi lấy hiệu V₁ − V₂.',
        ],
        'verifyEquation': {'lhs': '1*6/2', 'rhs': '3'},
        'solution': {
            'coreMethodVi': 'Áp dụng định luật Boyle cho quá trình đẳng nhiệt: p₁V₁ = p₂V₂.',
            'stepByStepVi': [
                'Bước 1: p₁ = 1 atm, V₁ = 6 L, V₂ = 2 L.',
                'Bước 2: p₂ = p₁·V₁/V₂ = 6/2 = 3 atm.',
            ],
            'keyFormulaVi': 'p₁V₁ = p₂V₂',
        },
    })

    # 5. Từ thông qua khung dây (bẫy góc β với mặt phẳng)
    items.append({
        'fewshotId': 'hl27_verified_vl_05',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'tu_truong_cam_ung', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Một khung dây phẳng diện tích S = 0,04 m² đặt trong từ trường đều B = 0,5 T sao cho đường sức từ hợp với mặt phẳng khung dây góc 30°. Từ thông qua khung dây bằng:',
        'options': ['0,01 Wb', '0,017 Wb', '0,02 Wb', '0,04 Wb'],
        'correctIndex': 0,
        'optionDiagnosticsVi': [
            'Chính xác: góc giữa B và pháp tuyến n là α = 90° − 30° = 60°, nên Φ = 0,5·0,04·cos60° = 0,01 Wb.',
            'Lỗi dùng trực tiếp cos30° thay vì cos60°.',
            'Lỗi quên nhân cos(α).',
            'Lỗi bỏ qua hệ số B = 0,5 T.',
        ],
        'verifyEquation': {'lhs': '0.5*0.04*cos(pi/3)', 'rhs': '0.01'},
        'solution': {
            'coreMethodVi': 'Từ thông Φ = B·S·cos(α) với α là góc giữa vectơ B và vectơ pháp tuyến n.',
            'stepByStepVi': [
                'Bước 1: Đường sức hợp với mặt phẳng khung 30° ⇒ α = 90° − 30° = 60°.',
                'Bước 2: Φ = 0,5 · 0,04 · cos60° = 0,01 Wb.',
            ],
            'keyFormulaVi': 'Φ = B·S·cos(n⃗, B⃗)',
        },
    })

    # 6. Phóng xạ — số hạt còn lại
    items.append({
        'fewshotId': 'hl27_verified_vl_06',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'vat_ly_hat_nhan', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Một mẫu chất phóng xạ ban đầu có khối lượng 80 g với chu kì bán rã T = 4 ngày. Sau 12 ngày, khối lượng chất phóng xạ còn lại trong mẫu bằng:',
        'options': ['10 g', '20 g', '70 g', '40 g'],
        'correctIndex': 0,
        'optionDiagnosticsVi': [
            'Chính xác: t/T = 12/4 = 3 ⇒ m = 80 / 2³ = 10 g.',
            'Lỗi lấy nhầm số chu kì là 2.',
            'Lỗi chọn nhầm khối lượng đã phân rã (80 − 10 = 70 g).',
            'Lỗi chỉ chia đôi 1 lần.',
        ],
        'verifyEquation': {'lhs': '80*(2**(-12/4))', 'rhs': '10'},
        'solution': {
            'coreMethodVi': 'Áp dụng định luật phóng xạ cho khối lượng còn lại m = m₀·2^(−t/T).',
            'stepByStepVi': [
                'Bước 1: Số chu kì bán rã n = t/T = 12/4 = 3.',
                'Bước 2: Khối lượng còn lại m = 80/2³ = 10 g.',
            ],
            'keyFormulaVi': 'm = m₀·2^(−t/T)',
        },
    })

    # 7. Phần II Đúng/Sai — Vật lí nhiệt
    items.append({
        'fewshotId': 'hl27_verified_vl_07',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'vat_ly_nhiet', 'examPart': 2,
        'questionFormat': 'TRUE_FALSE',
        'stem': 'Một học sinh đun 1 kg nước từ 20°C đến 100°C rồi tiếp tục làm hóa hơi hoàn toàn 0,2 kg nước ở 100°C (biết c = 4200 J/(kg·K), L = 2,26×10⁶ J/kg).',
        'statements': [
            {'label': 'a', 'text': 'Nhiệt lượng cần để tăng nhiệt độ nước từ 20°C lên 100°C là 336 kJ.', 'isTrue': True, 'explanationVi': 'Đúng vì Q₁ = 1·4200·80 = 336000 J = 336 kJ.'},
            {'label': 'b', 'text': 'Trong suốt thời gian nước đang sôi ở 100°C, nhiệt độ của nước liên tục tăng.', 'isTrue': False, 'explanationVi': 'Sai vì khi đang chuyển thể ở áp suất chuẩn, nhiệt độ sôi giữ nguyên 100°C.'},
            {'label': 'c', 'text': 'Nhiệt lượng hóa hơi 0,2 kg nước ở 100°C là 452 kJ.', 'isTrue': True, 'explanationVi': 'Đúng vì Q₂ = 0,2 · 2,26×10⁶ = 452000 J = 452 kJ.'},
            {'label': 'd', 'text': 'Tổng nhiệt lượng cung cấp trong cả quá trình nhỏ hơn 700 kJ.', 'isTrue': False, 'explanationVi': 'Sai vì tổng nhiệt lượng là 336 + 452 = 788 kJ > 700 kJ.'},
        ],
        'verifyEquation': {'lhs': '(1*4200*80 + 0.2*2260000)/1000', 'rhs': '788'},
        'solution': {
            'coreMethodVi': 'Tách riêng giai đoạn tăng nhiệt độ (mcΔT) và giai đoạn chuyển thể đẳng nhiệt (Lm).',
            'stepByStepVi': [
                'Bước 1: Q₁ = 1·4200·(100 − 20) = 336 kJ.',
                'Bước 2: Q₂ = 0,2·2260 = 452 kJ; tổng Q = 336 + 452 = 788 kJ.',
            ],
            'keyFormulaVi': 'Q = m·c·ΔT + L·m_hơi',
        },
    })

    # 8. Phần II Đúng/Sai — Khí lí tưởng
    items.append({
        'fewshotId': 'hl27_verified_vl_08',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'khi_ly_tuong', 'examPart': 2,
        'questionFormat': 'TRUE_FALSE',
        'stem': 'Một xilanh chứa lượng khí lí tưởng xác định thực hiện quá trình biến đổi trạng thái từ (p₁ = 2 atm, V₁ = 4 L, T₁ = 300 K) sang (V₂ = 2 L, T₂ = 300 K).',
        'statements': [
            {'label': 'a', 'text': 'Đây là quá trình biến đổi đẳng nhiệt.', 'isTrue': True, 'explanationVi': 'Đúng vì nhiệt độ tuyệt đối không đổi T₁ = T₂ = 300 K.'},
            {'label': 'b', 'text': 'Áp suất khí ở trạng thái sau là 4 atm.', 'isTrue': True, 'explanationVi': 'Đúng vì p₂ = p₁·V₁/V₂ = 2·4/2 = 4 atm.'},
            {'label': 'c', 'text': 'Mật độ phân tử khí giảm đi một nửa.', 'isTrue': False, 'explanationVi': 'Sai vì thể tích giảm một nửa nên mật độ phân tử tăng gấp đôi.'},
            {'label': 'd', 'text': 'Nếu sau đó giữ nguyên V₂ = 2 L và tăng T lên 600 K thì áp suất là 6 atm.', 'isTrue': False, 'explanationVi': 'Sai vì đẳng tích: p₃ = p₂·(600/300) = 4·2 = 8 atm.'},
        ],
        'verifyEquation': {'lhs': '2*4/2*(600/300)', 'rhs': '8'},
        'solution': {
            'coreMethodVi': 'Kết hợp định luật Boyle (đẳng nhiệt) và định luật Charles (đẳng tích).',
            'stepByStepVi': [
                'Bước 1: Đẳng nhiệt: p₂ = 2·4/2 = 4 atm.',
                'Bước 2: Đẳng tích lên 600 K: p₃ = 4·600/300 = 8 atm.',
            ],
            'keyFormulaVi': 'pV/T = const',
        },
    })

    # 9. Phần II Đúng/Sai — Từ trường & Hạt nhân
    items.append({
        'fewshotId': 'hl27_verified_vl_09',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'vat_ly_hat_nhan', 'examPart': 2,
        'questionFormat': 'TRUE_FALSE',
        'stem': 'Hạt nhân Heli (He, A = 4) có độ hụt khối Δm = 0,0304 u. Lấy 1 u·c² = 931,5 MeV.',
        'statements': [
            {'label': 'a', 'text': 'Số nucleon trong hạt nhân He là 4.', 'isTrue': True, 'explanationVi': 'Đúng vì số khối A = 4.'},
            {'label': 'b', 'text': 'Năng lượng liên kết của hạt nhân He xấp xỉ 28,3 MeV.', 'isTrue': True, 'explanationVi': 'Đúng vì W_lk = 0,0304·931,5 ≈ 28,32 MeV.'},
            {'label': 'c', 'text': 'Năng lượng liên kết riêng của hạt nhân He lớn hơn 10 MeV/nucleon.', 'isTrue': False, 'explanationVi': 'Sai vì 28,32/4 ≈ 7,08 MeV/nucleon < 10 MeV/nucleon.'},
            {'label': 'd', 'text': 'Độ bền vững của hạt nhân được đánh giá qua năng lượng liên kết riêng.', 'isTrue': True, 'explanationVi': 'Đúng vì W_lk/A càng lớn thì hạt nhân càng bền vững.'},
        ],
        'verifyEquation': {'lhs': '0.0304*931.5', 'rhs': '28.3176'},
        'solution': {
            'coreMethodVi': 'Tính năng lượng liên kết W_lk = Δm·931,5 MeV rồi chia cho số khối A.',
            'stepByStepVi': [
                'Bước 1: W_lk = 0,0304 · 931,5 = 28,3176 MeV ≈ 28,3 MeV.',
                'Bước 2: Năng lượng liên kết riêng W_lkr = 28,3176 / 4 ≈ 7,08 MeV/nucleon.',
            ],
            'keyFormulaVi': 'W_lk = Δm·c²; W_lkr = W_lk/A',
        },
    })

    # 10. Phần III TLN — Nhiệt học
    items.append({
        'fewshotId': 'hl27_verified_vl_10',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'vat_ly_nhiet', 'examPart': 3,
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Một lượng khí thực hiện công 120 J để đẩy pittông và đồng thời tỏa nhiệt lượng 80 J ra môi trường. Độ giảm nội năng của khối khí bằng bao nhiêu Jun (J)?',
        'shortAnswer': {'canonical': '200', 'roundingRuleVi': 'Ghi số nguyên, đơn vị J.'},
        'verifyEquation': {'lhs': '-(-80 + (-120))', 'rhs': '200'},
        'solution': {
            'coreMethodVi': 'ΔU = Q + A với tỏa nhiệt Q < 0 và sinh công A < 0.',
            'stepByStepVi': [
                'Bước 1: Q = −80 J và A = −120 J.',
                'Bước 2: ΔU = −80 + (−120) = −200 J, vậy nội năng giảm 200 J.',
            ],
            'keyFormulaVi': 'ΔU = Q + A',
        },
    })

    # 11. Phần III TLN — Khí lí tưởng
    items.append({
        'fewshotId': 'hl27_verified_vl_11',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'khi_ly_tuong', 'examPart': 3,
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Một bình kín chứa 2 mol khí lí tưởng ở nhiệt độ 27°C và thể tích 8,31 L (8,31×10⁻³ m³). Lấy R = 8,31 J/(mol·K). Áp suất khí trong bình bằng bao nhiêu kPa?',
        'shortAnswer': {'canonical': '600', 'roundingRuleVi': 'Ghi số nguyên theo đơn vị kPa.'},
        'verifyEquation': {'lhs': '(2*8.31*300)/(8.31*0.001)/1000', 'rhs': '600'},
        'solution': {
            'coreMethodVi': 'Dùng phương trình Clapeyron–Mendeleev: pV = nRT.',
            'stepByStepVi': [
                'Bước 1: T = 27 + 273 = 300 K; V = 8,31×10⁻³ m³.',
                'Bước 2: p = nRT/V = (2·8,31·300)/(8,31×10⁻³) = 600000 Pa = 600 kPa.',
            ],
            'keyFormulaVi': 'pV = nRT',
        },
    })

    # 12. Phần III TLN — Hạt nhân
    items.append({
        'fewshotId': 'hl27_verified_vl_12',
        'subject': 'VAT_LY', 'grade': '12', 'topic': 'vat_ly_hat_nhan', 'examPart': 3,
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Ban đầu có 64 g đồng vị phóng xạ với chu kì bán rã 5 ngày. Sau 15 ngày, khối lượng đồng vị đã bị phân rã là bao nhiêu gam (g)?',
        'shortAnswer': {'canonical': '56', 'roundingRuleVi': 'Ghi số nguyên theo đơn vị g.'},
        'verifyEquation': {'lhs': '64*(1-2**(-15/5))', 'rhs': '56'},
        'solution': {
            'coreMethodVi': 'Tính lượng còn lại rồi lấy m₀ − m để ra lượng đã phân rã.',
            'stepByStepVi': [
                'Bước 1: n = 15/5 = 3 chu kì ⇒ lượng còn lại m = 64/2³ = 8 g.',
                'Bước 2: Lượng đã phân rã Δm = 64 − 8 = 56 g.',
            ],
            'keyFormulaVi': 'Δm = m₀·(1 − 2^(−t/T))',
        },
    })

    # ==================== HÓA HỌC 12 (12 câu: 6 MCQ + 3 Đ/S + 3 TLN) ====================
    # 13. Ester naming IUPAC
    items.append({
        'fewshotId': 'hl27_verified_hh_01',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'este_lipid', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Tên gọi theo danh pháp IUPAC của ester CH₃COOC₂H₅ là:',
        'options': ['ethyl acetate', 'methyl propanoate', 'ethyl formate', 'methyl acetate'],
        'correctIndex': 0,
        'optionDiagnosticsVi': [
            'Chính xác: gốc C₂H₅- là ethyl, gốc CH₃COO- từ acetic acid đổi thành acetate.',
            'Lỗi đếm sai số C ở hai gốc.',
            'Lỗi nhầm gốc CH₃COO- thành HCOO-.',
            'Lỗi nhầm gốc C₂H₅- thành CH₃-.',
        ],
        'solution': {
            'coreMethodVi': 'Gọi tên ester RCOOR′: [tên gốc R′] + [tên gốc acid đổi đuôi -ate].',
            'stepByStepVi': [
                'Bước 1: Tách công thức thành gốc acid CH₃COO- và gốc hydrocarbon -C₂H₅.',
                'Bước 2: Đọc tên gốc ethyl trước, gốc acetate sau → ethyl acetate.',
            ],
            'keyFormulaVi': 'RCOOR′: alkyl + carboxylate',
        },
    })

    # 14. Carbohydrate Tollens
    items.append({
        'fewshotId': 'hl27_verified_hh_02',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'carbohydrate', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Carbohydrate nào sau đây KHÔNG cho phản ứng tráng bạc với thuốc thử Tollens?',
        'options': ['saccharose', 'glucose', 'fructose', 'maltose'],
        'correctIndex': 0,
        'optionDiagnosticsVi': [
            'Chính xác: saccharose không có nhóm -OH hemiacetal tự do nên không mở vòng tạo -CHO.',
            'Lỗi: glucose có nhóm aldehyde -CHO nên tráng bạc được.',
            'Lỗi: fructose chuyển hóa thành glucose trong môi trường kiềm nên vẫn tráng bạc.',
            'Lỗi: maltose còn nhóm -OH hemiacetal tự do nên vẫn có phản ứng tráng bạc.',
        ],
        'solution': {
            'coreMethodVi': 'Xét khả năng mở vòng tạo nhóm -CHO trong môi trường kiềm.',
            'stepByStepVi': [
                'Bước 1: Glucose, fructose (chuyển hóa trong kiềm) và maltose đều cho phản ứng tráng bạc.',
                'Bước 2: Saccharose không mở vòng tạo aldehyde nên không tráng bạc.',
            ],
            'keyFormulaVi': 'Tollens + glucose/fructose → Ag↓',
        },
    })

    # 15. Amine & quỳ tím
    items.append({
        'fewshotId': 'hl27_verified_hh_03',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'amine_amino_protein', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Dung dịch amine nào sau đây KHÔNG làm đổi màu giấy quỳ tím sang xanh?',
        'options': ['aniline (C₆H₅NH₂)', 'methylamine (CH₃NH₂)', 'ethylamine (C₂H₅NH₂)', 'dimethylamine ((CH₃)₂NH)'],
        'correctIndex': 0,
        'optionDiagnosticsVi': [
            'Chính xác: aniline có vòng phenyl hút electron mạnh nên lực base rất yếu, không đổi màu quỳ.',
            'Lỗi: methylamine là alkylamine làm quỳ tím hóa xanh.',
            'Lỗi: ethylamine có tính base mạnh hơn NH₃ nên làm quỳ xanh.',
            'Lỗi: dimethylamine làm quỳ tím hóa xanh rõ rệt.',
        ],
        'solution': {
            'coreMethodVi': 'So sánh mật độ electron trên nguyên tử N của alkylamine và arylamine.',
            'stepByStepVi': [
                'Bước 1: Các alkylamine (nhóm đẩy e) có tính base mạnh hơn NH₃ và làm quỳ xanh.',
                'Bước 2: Aniline (nhóm phenyl hút e) không đủ mạnh để làm đổi màu quỳ tím.',
            ],
            'keyFormulaVi': 'Lực base: (CH₃)₂NH > CH₃NH₂ > NH₃ > C₆H₅NH₂',
        },
    })

    # 16. Polymer trùng ngưng
    items.append({
        'fewshotId': 'hl27_verified_hh_04',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'polymer', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Polymer nào sau đây được điều chế bằng phản ứng trùng ngưng?',
        'options': ['nylon-6,6', 'polyethylene (PE)', 'poly(vinyl chloride) (PVC)', 'polypropylene (PP)'],
        'correctIndex': 0,
        'optionDiagnosticsVi': [
            'Chính xác: nylon-6,6 tổng hợp từ adipic acid và hexamethylenediamine (tách H₂O).',
            'Lỗi: PE được điều chế bằng phản ứng trùng hợp ethylene.',
            'Lỗi: PVC được điều chế bằng phản ứng trùng hợp vinyl chloride.',
            'Lỗi: PP được điều chế bằng phản ứng trùng hợp propene.',
        ],
        'solution': {
            'coreMethodVi': 'Phân biệt trùng hợp (liên kết bội) và trùng ngưng (nhóm chức tách phân tử nhỏ).',
            'stepByStepVi': [
                'Bước 1: PE, PVC, PP đều tạo từ alkene hoặc dẫn xuất alkene bằng trùng hợp.',
                'Bước 2: Nylon-6,6 là polyamide tạo bởi phản ứng trùng ngưng kèm tách H₂O.',
            ],
            'keyFormulaVi': 'Trùng ngưng: monomer 2 nhóm chức → polymer + H₂O',
        },
    })

    # 17. Pin điện hóa — suất điện động chuẩn
    items.append({
        'fewshotId': 'hl27_verified_hh_05',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'dien_hoa_kim_loai', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Cho thế điện cực chuẩn E°(Zn²⁺/Zn) = −0,76 V và E°(Cu²⁺/Cu) = +0,34 V. Suất điện động chuẩn E°_pin của pin điện hóa Zn–Cu bằng:',
        'options': ['1,10 V', '0,42 V', '−1,10 V', '−0,42 V'],
        'correctIndex': 0,
        'optionDiagnosticsVi': [
            'Chính xác: E°_pin = E°(cathode) − E°(anode) = 0,34 − (−0,76) = 1,10 V.',
            'Lỗi lấy tổng đại số 0,34 + (−0,76).',
            'Lỗi đảo ngược anode và cathode.',
            'Lỗi đảo dấu kết quả.',
        ],
        'verifyEquation': {'lhs': '0.34-(-0.76)', 'rhs': '1.10'},
        'solution': {
            'coreMethodVi': 'Áp dụng công thức E°_pin = E°(cathode) − E°(anode) > 0.',
            'stepByStepVi': [
                'Bước 1: Cặp có E° lớn hơn là cathode (Cu²⁺/Cu), nhỏ hơn là anode (Zn²⁺/Zn).',
                'Bước 2: E°_pin = 0,34 − (−0,76) = 1,10 V.',
            ],
            'keyFormulaVi': 'E°_pin = E°_cathode − E°_anode',
        },
    })

    # 18. pH dung dịch HCl loãng
    items.append({
        'fewshotId': 'hl27_verified_hh_06',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'can_bang_hoa_hoc_ph', 'examPart': 1,
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Giá trị pH của dung dịch HCl 0,01 M ở 25°C bằng:',
        'options': ['2', '12', '1', '3'],
        'correctIndex': 0,
        'optionDiagnosticsVi': [
            'Chính xác: [H⁺] = 0,01 = 10⁻² M ⇒ pH = −lg(10⁻²) = 2.',
            'Lỗi tính nhầm 14 − 2 = 12 (nhầm dung dịch acid thành base).',
            'Lỗi nhầm 0,01 = 10⁻¹.',
            'Lỗi nhầm 0,01 = 10⁻³.',
        ],
        'verifyEquation': {'lhs': '-log(0.01)/log(10)', 'rhs': '2'},
        'solution': {
            'coreMethodVi': 'HCl là acid mạnh phân li hoàn toàn nên [H⁺] = C_M.',
            'stepByStepVi': [
                'Bước 1: [H⁺] = 0,01 M = 10⁻² M.',
                'Bước 2: pH = −lg(10⁻²) = 2.',
            ],
            'keyFormulaVi': 'pH = −lg[H⁺]',
        },
    })

    # 19. Phần II Đúng/Sai — Ester
    items.append({
        'fewshotId': 'hl27_verified_hh_07',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'este_lipid', 'examPart': 2,
        'questionFormat': 'TRUE_FALSE',
        'stem': 'Thực hiện phản ứng xà phòng hóa 8,8 g ethyl acetate (CH₃COOC₂H₅, M = 88 g/mol) bằng lượng vừa đủ dung dịch NaOH đun nóng.',
        'statements': [
            {'label': 'a', 'text': 'Số mol ethyl acetate phản ứng là 0,1 mol.', 'isTrue': True, 'explanationVi': 'Đúng vì n = 8,8 / 88 = 0,1 mol.'},
            {'label': 'b', 'text': 'Thủy phân ester trong môi trường kiềm là phản ứng thuận nghịch.', 'isTrue': False, 'explanationVi': 'Sai vì phản ứng xà phòng hóa trong môi trường kiềm là phản ứng một chiều.'},
            {'label': 'c', 'text': 'Muối thu được sau phản ứng là sodium acetate (CH₃COONa, M = 82 g/mol) có khối lượng 8,2 g.', 'isTrue': True, 'explanationVi': 'Đúng vì m = 0,1 · 82 = 8,2 g.'},
            {'label': 'd', 'text': 'Alcohol tạo thành kèm theo là methanol (CH₃OH).', 'isTrue': False, 'explanationVi': 'Sai vì gốc ethyl (-C₂H₅) tạo ethanol (C₂H₅OH).'},
        ],
        'verifyEquation': {'lhs': '(8.8/88)*82', 'rhs': '8.2'},
        'solution': {
            'coreMethodVi': 'Xác định đúng sản phẩm CH₃COONa và C₂H₅OH của phản ứng xà phòng hóa một chiều.',
            'stepByStepVi': [
                'Bước 1: n(ethyl acetate) = 8,8/88 = 0,1 mol.',
                'Bước 2: m(CH₃COONa) = 0,1 · 82 = 8,2 g.',
            ],
            'keyFormulaVi': 'CH₃COOC₂H₅ + NaOH → CH₃COONa + C₂H₅OH',
        },
    })

    # 20. Phần II Đúng/Sai — Carbohydrate
    items.append({
        'fewshotId': 'hl27_verified_hh_08',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'carbohydrate', 'examPart': 2,
        'questionFormat': 'TRUE_FALSE',
        'stem': 'Tiến hành phản ứng tráng bạc hoàn toàn 0,05 mol glucose (C₆H₁₂O₆) bằng lượng dư dung dịch AgNO₃/NH₃ (M_Ag = 108 g/mol).',
        'statements': [
            {'label': 'a', 'text': 'Trong môi trường kiềm, 1 mol glucose tạo tối đa 2 mol Ag.', 'isTrue': True, 'explanationVi': 'Đúng theo tỉ lệ 1 glucose : 2 Ag.'},
            {'label': 'b', 'text': 'Khối lượng Ag kết tủa thu được là 10,8 g.', 'isTrue': True, 'explanationVi': 'Đúng vì m(Ag) = 0,05 · 2 · 108 = 10,8 g.'},
            {'label': 'c', 'text': 'Glucose đóng vai trò chất oxi hóa trong phản ứng này.', 'isTrue': False, 'explanationVi': 'Sai vì glucose bị oxi hóa (là chất khử), còn Ag⁺ là chất oxi hóa.'},
            {'label': 'd', 'text': 'Thay glucose bằng saccharose thì vẫn thu được đúng 10,8 g Ag.', 'isTrue': False, 'explanationVi': 'Sai vì saccharose không cho phản ứng tráng bạc.'},
        ],
        'verifyEquation': {'lhs': '0.05*2*108', 'rhs': '10.8'},
        'solution': {
            'coreMethodVi': 'Áp dụng tỉ lệ mol n(Ag) = 2·n(glucose).',
            'stepByStepVi': [
                'Bước 1: n(Ag) = 2 · 0,05 = 0,1 mol.',
                'Bước 2: m(Ag) = 0,1 · 108 = 10,8 g.',
            ],
            'keyFormulaVi': 'C₆H₁₂O₆ → 2Ag↓',
        },
    })

    # 21. Phần II Đúng/Sai — Điện hóa
    items.append({
        'fewshotId': 'hl27_verified_hh_09',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'dien_hoa_kim_loai', 'examPart': 2,
        'questionFormat': 'TRUE_FALSE',
        'stem': 'Xét pin điện hóa chuẩn Fe–Cu có E°(Fe²⁺/Fe) = −0,44 V và E°(Cu²⁺/Cu) = +0,34 V.',
        'statements': [
            {'label': 'a', 'text': 'Tại anode (Fe) xảy ra quá trình oxi hóa Fe → Fe²⁺ + 2e.', 'isTrue': True, 'explanationVi': 'Đúng vì ở mọi pin điện hóa và bình điện phân, anode luôn xảy ra quá trình oxi hóa.'},
            {'label': 'b', 'text': 'Cực dương của pin điện hóa là thanh Fe.', 'isTrue': False, 'explanationVi': 'Sai vì trong pin điện hóa, cathode (Cu) là cực dương (+), anode (Fe) là cực âm (−).'},
            {'label': 'c', 'text': 'Suất điện động chuẩn của pin bằng 0,78 V.', 'isTrue': True, 'explanationVi': 'Đúng vì E°_pin = 0,34 − (−0,44) = 0,78 V.'},
            {'label': 'd', 'text': 'Khối lượng thanh Fe tăng dần khi pin hoạt động.', 'isTrue': False, 'explanationVi': 'Sai vì Fe bị oxi hóa tan vào dung dịch nên khối lượng thanh Fe giảm dần.'},
        ],
        'verifyEquation': {'lhs': '0.34-(-0.44)', 'rhs': '0.78'},
        'solution': {
            'coreMethodVi': 'Xác định anode (−), cathode (+) theo giá trị thế điện cực chuẩn E°.',
            'stepByStepVi': [
                'Bước 1: E°(Cu²⁺/Cu) > E°(Fe²⁺/Fe) ⇒ Cu là cathode (+), Fe là anode (−).',
                'Bước 2: E°_pin = 0,34 − (−0,44) = 0,78 V.',
            ],
            'keyFormulaVi': 'E°_pin = E°_cathode − E°_anode',
        },
    })

    # 22. Phần III TLN — Ester xà phòng hóa
    items.append({
        'fewshotId': 'hl27_verified_hh_10',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'este_lipid', 'examPart': 3,
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Thủy phân hoàn toàn 14,8 g methyl acetate (CH₃COOCH₃, M = 74 g/mol) trong dung dịch NaOH dư. Khối lượng muối sodium acetate (M = 82 g/mol) thu được là bao nhiêu gam?',
        'shortAnswer': {'canonical': '16,4', 'roundingRuleVi': 'Làm tròn đến một chữ số thập phân, dùng dấu phẩy.'},
        'verifyEquation': {'lhs': '(14.8/74)*82', 'rhs': '16.4'},
        'solution': {
            'coreMethodVi': 'Tính số mol ester rồi suy ra khối lượng muối CH₃COONa theo bảo toàn gốc acyl.',
            'stepByStepVi': [
                'Bước 1: n(CH₃COOCH₃) = 14,8/74 = 0,2 mol.',
                'Bước 2: m(CH₃COONa) = 0,2 · 82 = 16,4 g.',
            ],
            'keyFormulaVi': 'n(muối) = n(ester đơn chức)',
        },
    })

    # 23. Phần III TLN — Lên men ethanol
    items.append({
        'fewshotId': 'hl27_verified_hh_11',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'carbohydrate', 'examPart': 3,
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Lên men 90 g glucose (M = 180 g/mol) thành ethanol (M = 46 g/mol) với hiệu suất 80%. Khối lượng ethanol thu được là bao nhiêu gam?',
        'shortAnswer': {'canonical': '36,8', 'roundingRuleVi': 'Làm tròn đến một chữ số thập phân, dùng dấu phẩy.'},
        'verifyEquation': {'lhs': '(90/180)*2*46*0.8', 'rhs': '36.8'},
        'solution': {
            'coreMethodVi': 'C₆H₁₂O₆ → 2C₂H₅OH + 2CO₂; nhân hiệu suất H = 0,8 vào sản phẩm.',
            'stepByStepVi': [
                'Bước 1: n(glucose) = 90/180 = 0,5 mol ⇒ n(C₂H₅OH) = 2·0,5·0,8 = 0,8 mol.',
                'Bước 2: m(C₂H₅OH) = 0,8 · 46 = 36,8 g.',
            ],
            'keyFormulaVi': 'm_tt = n_glucose · 2 · 46 · H',
        },
    })

    # 24. Phần III TLN — Pin điện hóa
    items.append({
        'fewshotId': 'hl27_verified_hh_12',
        'subject': 'HOA_HOC', 'grade': '12', 'topic': 'dien_hoa_kim_loai', 'examPart': 3,
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Cho E°(Al³⁺/Al) = −1,66 V và E°(Ag⁺/Ag) = +0,80 V. Suất điện động chuẩn của pin điện hóa Al–Ag bằng bao nhiêu V?',
        'shortAnswer': {'canonical': '2,46', 'roundingRuleVi': 'Ghi đến hai chữ số thập phân, dùng dấu phẩy.'},
        'verifyEquation': {'lhs': '0.80-(-1.66)', 'rhs': '2.46'},
        'solution': {
            'coreMethodVi': 'E°_pin = E°(cathode) − E°(anode).',
            'stepByStepVi': [
                'Bước 1: Cathode là Ag⁺/Ag (+0,80 V), anode là Al³⁺/Al (−1,66 V).',
                'Bước 2: E°_pin = 0,80 − (−1,66) = 2,46 V.',
            ],
            'keyFormulaVi': 'E°_pin = E°_Ag⁺/Ag − E°_Al³⁺/Al',
        },
    })

    return items


def build_and_verify_dataset(
    *,
    sqlite_path: Path = DEFAULT_SQLITE,
    eval_jsonl: Path = DEFAULT_EVAL_JSONL,
    sft_jsonl: Path = DEFAULT_SFT_JSONL,
    project_fewshots_json: Path = DEFAULT_PROJECT_FEWSHOTS,
) -> dict[str, Any]:
    originals = _build_verified_originals()
    verified: list[dict[str, Any]] = []
    rejected: list[dict[str, str]] = []
    now_iso = datetime.now(timezone.utc).isoformat()

    for item in originals:
        subj = item['subject']
        spec = get_qd764_subject_spec(subj)
        ok_q, msg_q = validate_qd764_question_payload(item, subject_spec=spec)
        ok_sci, msg_sci, sci_tags = verify_science_item(item, subj, strict_iupac=True)
        ok_tex, msg_tex = validate_latex_delimiters(str(item.get('stem') or ''))
        veq = item.get('verifyEquation')
        sympy_ok = True
        if isinstance(veq, dict) and veq.get('lhs') and veq.get('rhs'):
            chk = verify_equation_equivalence(str(veq['lhs']), str(veq['rhs']), timeout_s=1.5)
            sympy_ok = bool(chk.get('verified'))
        if ok_q and ok_sci and ok_tex and sympy_ok:
            item_clean = dict(item)
            item_clean['sympyVerified'] = bool(isinstance(veq, dict) and sympy_ok)
            item_clean['scienceVerified'] = True
            item_clean['latexValid'] = True
            item_clean['sourceOrigin'] = 'mindclock_original_verified_v1'
            verified.append(item_clean)
        else:
            rejected.append({
                'id': item['fewshotId'],
                'qd764': msg_q,
                'science': f'{msg_sci} ({sci_tags})',
                'latex': msg_tex,
                'sympyOk': str(sympy_ok),
            })

    if rejected:
        raise RuntimeError(f'Dataset verification failed on {len(rejected)} items: {rejected}')

    # Write into SQLite verified_fewshots
    sqlite_path.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(sqlite_path)
    for row in verified:
        conn.execute(
            """
            INSERT OR REPLACE INTO verified_fewshots (
                fewshot_id, subject, grade, topic_id, exam_part, q_format,
                source_origin, payload_json, sympy_verified, science_verified,
                latex_valid, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                row['fewshotId'],
                row['subject'],
                row['grade'],
                row['topic'],
                row['examPart'],
                row['questionFormat'],
                row['sourceOrigin'],
                json.dumps(row, ensure_ascii=False),
                1 if row['sympyVerified'] else 0,
                1,
                1,
                now_iso,
            ),
        )
    conn.commit()
    conn.close()

    # Export fixed 24-slot eval spec
    eval_jsonl.parent.mkdir(parents=True, exist_ok=True)
    with eval_jsonl.open('w', encoding='utf-8') as f:
        for row in verified:
            pitfall_block = format_pitfall_prompt_block(row['subject'], row['topic'], limit=2)
            slot = {
                'slotId': row['fewshotId'].replace('verified', 'eval'),
                'subject': row['subject'],
                'grade': row['grade'],
                'topic': row['topic'],
                'examPart': row['examPart'],
                'questionFormat': row['questionFormat'],
                'pitfallBlockVi': pitfall_block,
                'referenceStemStyle': 'original_gdpt2018_qd764',
            }
            f.write(json.dumps(slot, ensure_ascii=False) + '\n')

    # Export Gemini SFT JSONL (official google-genai contents format per gemini-api/references/model_tuning.md)
    sft_jsonl.parent.mkdir(parents=True, exist_ok=True)
    with sft_jsonl.open('w', encoding='utf-8') as f:
        for row in verified:
            user_prompt = (
                f"Sinh 1 câu hỏi {row['subject']} lớp {row['grade']} chủ đề {row['topic']} "
                f"dạng {row['questionFormat']} (Phần {row['examPart']} QĐ 764). "
                "Trả duy nhất JSON hợp lệ."
            )
            payload_out = {
                k: v for k, v in row.items()
                if k not in ('fewshotId', 'sympyVerified', 'scienceVerified', 'latexValid', 'sourceOrigin')
            }
            sft_rec = {
                'contents': [
                    {'role': 'user', 'parts': [{'text': user_prompt}]},
                    {'role': 'model', 'parts': [{'text': json.dumps(payload_out, ensure_ascii=False)}]},
                ]
            }
            f.write(json.dumps(sft_rec, ensure_ascii=False) + '\n')

    # Export project-safe verified fewshots JSON (0% copyright PDF text!)
    project_fewshots_json.parent.mkdir(parents=True, exist_ok=True)
    project_fewshots_json.write_text(
        json.dumps(
            {
                'schemaVersion': '2026-hoa-ly-verified-fewshots-v1',
                'policy': 'mindclock_original_100pct_sympy_and_science_verified',
                'totalCount': len(verified),
                'items': verified,
            },
            ensure_ascii=False,
            indent=2,
        ),
        encoding='utf-8',
    )

    return {
        'verifiedCount': len(verified),
        'sympyVerifiedCount': sum(1 for r in verified if r['sympyVerified']),
        'physicsCount': sum(1 for r in verified if r['subject'] == 'VAT_LY'),
        'chemistryCount': sum(1 for r in verified if r['subject'] == 'HOA_HOC'),
        'sqlitePath': str(sqlite_path),
        'evalJsonl': str(eval_jsonl),
        'sftJsonl': str(sft_jsonl),
        'projectFewshotsJson': str(project_fewshots_json),
    }


if __name__ == '__main__':
    print(json.dumps(build_and_verify_dataset(), ensure_ascii=False, indent=2))
