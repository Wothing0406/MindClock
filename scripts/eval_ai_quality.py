"""Đánh giá chất lượng AI toàn diện trên cả 12 môn THPT (`T222`).

Đo lường thực tế, hoàn toàn deterministic (không đốt quota `GEMINI_API_KEY`):
- Cả 12 môn THPT (`TOAN`, `VAT_LY`, `HOA_HOC`, `SINH_HOC`, `NGU_VAN`, `LICH_SU`, `DIA_LY`,
  `TIN_HOC`, `TIENG_ANH`, `GDKT_PL`, `CONG_NGHE_CN`, `CONG_NGHE_NN`)
- Đối đầu (adversarial) SymPy equivalence + AST safety + expectedNumeric + QĐ 764
- Đối đầu science rules (`VAT_LY`, `HOA_HOC`)
- Độ duy nhất & cân bằng chủ đề 30 câu Boss (gồm QA-008: zero `archetype_exhausted` trên `VAT_LY` & `CONG_NGHE_CN`)
- Độ chính xác khóa sơ đồ theo môn
- Zero banned jargon trên output học thích nghi & circadian coffee guard sau 20:00

Ghi kết quả thật ra `docs/03-quality/eval_ai_quality_metrics.json`.
"""

from __future__ import annotations

from collections import Counter
from datetime import datetime, timezone
import json
import logging
from pathlib import Path
import sys
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
API_DIR = ROOT / 'services' / 'api'
if str(API_DIR) not in sys.path:
    sys.path.insert(0, str(API_DIR))

from sqlalchemy import create_engine  # noqa: E402
from sqlalchemy.orm import sessionmaker  # noqa: E402

from app.db.base import Base  # noqa: E402
from app.services.adaptive_elo import (  # noqa: E402
    BANNED_STUDENT_JARGON_RE,
    get_adaptive_profile,
    khoi_pace_and_drink_vi,
    record_adaptive_attempt,
)
from app.services.ai_dual_pass_verifier import verify_question_dual_pass  # noqa: E402
from app.services.boss_arena_service import (  # noqa: E402
    THPT_SUBJECT_BOSS_ROSTER,
    create_boss_encounter_bundle,
)
from app.services.diagram_spec_service import infer_question_diagram_spec  # noqa: E402
from app.services.firestore_bank_store import FirestoreBankStore  # noqa: E402
from app.services.science_verifier import verify_science_item  # noqa: E402

OUTPUT_PATH = ROOT / 'docs' / '03-quality' / 'eval_ai_quality_metrics.json'

ALL_12_SUBJECTS = tuple(THPT_SUBJECT_BOSS_ROSTER.keys())
COFFEE_RE_TERMS = ('cà phê', 'coffee', 'espresso', 'americano', 'bạc xỉu', 'cold brew')


class _WarningCaptureHandler(logging.Handler):
    def __init__(self) -> None:
        super().__init__(level=logging.WARNING)
        self.messages: list[str] = []

    def emit(self, record: logging.LogRecord) -> None:
        self.messages.append(record.getMessage())


def _collect_strings(obj: Any) -> list[str]:
    if isinstance(obj, str):
        return [obj]
    if isinstance(obj, dict):
        out: list[str] = []
        for v in obj.values():
            out.extend(_collect_strings(v))
        return out
    if isinstance(obj, list):
        out = []
        for item in obj:
            out.extend(_collect_strings(item))
        return out
    return []


def run_eval() -> dict[str, Any]:
    handler = _WarningCaptureHandler()
    qg_logger = logging.getLogger('app.services.question_generator')
    qg_logger.addHandler(handler)

    eng = create_engine('sqlite:///:memory:')
    Base.metadata.create_all(bind=eng)
    db = sessionmaker(bind=eng)()
    store = FirestoreBankStore(db)

    try:
        # 1. All 12 THPT subjects sanity, QĐ 764 format, verifierMeta, branch separation, zero jargon
        subject_results: dict[str, Any] = {}
        jargon_hits: list[str] = []
        branch_leaks = 0
        total_items_12 = 0
        passed_items_12 = 0
        verifier_meta_present = 0

        for subj in ALL_12_SUBJECTS:
            bundle = create_boss_encounter_bundle(
                store,
                subject_code=subj,
                grade_level='Lớp 12',
                user_id=f'eval12_{subj.lower()}',
                question_count=6,
                prefer_live_gemini=False,
            )
            qs = bundle['questions']
            subj_pass = 0
            subj_meta = 0
            subj_leak = False
            for q in qs:
                total_items_12 += 1
                v = verify_question_dual_pass(q, subject_code=subj, strict_image_honesty=True)
                if v.passed:
                    subj_pass += 1
                    passed_items_12 += 1
                vm = q.get('verifierMeta')
                if isinstance(vm, dict) and 'verifierPassed' in vm and 'symbolicChecked' in vm and 'source' in vm:
                    subj_meta += 1
                    verifier_meta_present += 1
                kind = (q.get('diagramSpec') or {}).get('kind')
                if subj == 'CONG_NGHE_CN' and kind == 'ph_scale_bar':
                    subj_leak = True
                    branch_leaks += 1
                if subj == 'CONG_NGHE_NN' and kind == 'three_phase_circuit':
                    subj_leak = True
                    branch_leaks += 1
                blob = ' '.join(
                    _collect_strings([q.get('stem'), q.get('options'), q.get('solution')])
                )
                m_j = BANNED_STUDENT_JARGON_RE.search(blob)
                if m_j:
                    jargon_hits.append(f'{subj}:{m_j.group(0)}')
            subject_results[subj] = {
                'count': len(qs),
                'verifierPassed': subj_pass,
                'verifierMetaCount': subj_meta,
                'branchLeak': subj_leak,
                'uniqueStems': len({q['stem'].strip() for q in qs}),
                'formats': dict(Counter(q['questionFormat'] for q in qs)),
            }

        # 2. Boss 30-question uniqueness & balance (3x10)
        boss_30_results: dict[str, Any] = {}
        exhausted_by_subj: dict[str, int] = {}
        for subj in ('HOA_HOC', 'VAT_LY', 'TOAN', 'CONG_NGHE_CN', 'CONG_NGHE_NN'):
            handler.messages.clear()
            qs30: list[dict[str, Any]] = []
            for _ in range(3):
                b = create_boss_encounter_bundle(
                    store,
                    subject_code=subj,
                    grade_level='Lớp 12',
                    user_id=f'eval30_{subj.lower()}',
                    question_count=10,
                    prefer_live_gemini=False,
                )
                qs30.extend(b['questions'])
            stems_c = Counter(q['stem'].strip() for q in qs30)
            topics_c = Counter(q['topic'] for q in qs30)
            top_topic, top_count = topics_c.most_common(1)[0]
            exhausted_n = sum(1 for m in handler.messages if 'archetype_exhausted' in m)
            exhausted_by_subj[subj] = exhausted_n
            boss_30_results[subj] = {
                'total': len(qs30),
                'unique': len(stems_c),
                'maxRepeat': max(stems_c.values()) if stems_c else 0,
                'topTopic': top_topic,
                'topTopicCount': top_count,
                'topics': dict(topics_c),
                'archetypeExhaustedWarnings': exhausted_n,
                'diagrams': dict(Counter((q.get('diagramSpec') or {}).get('kind') for q in qs30 if q.get('diagramSpec'))),
            }

        # 3. Adversarial SymPy equivalence tests
        sympy_cases = [
            (
                'valid_trig_identity',
                'TOAN',
                {
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'stem': 'Kiểm tra đẳng thức lượng giác sin²x + cos²x = 1.',
                    'options': ['1', '0', '2', '-1'],
                    'correctIndex': 0,
                    'verifyEquation': {'lhs': 'sin(x)**2 + cos(x)**2', 'rhs': '1'},
                    'solution': {'stepByStepVi': ['Bước 1: Áp dụng hằng đẳng thức lượng giác cơ bản.']},
                },
                True,
                None,
            ),
            (
                'valid_algebra_expand',
                'TOAN',
                {
                    'questionFormat': 'SHORT_ANSWER',
                    'stem': 'Tính giá trị (2 + 3)^2.',
                    'shortAnswer': {'canonical': '25', 'roundingRuleVi': 'Điền số nguyên.'},
                    'verifyEquation': {'lhs': '(2 + 3)**2', 'rhs': '25', 'expectedNumeric': 25},
                    'solution': {'stepByStepVi': ['Bước 1: 5^2 = 25.']},
                },
                True,
                None,
            ),
            (
                'bad_algebra_claim',
                'TOAN',
                {
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'stem': 'Khai triển (x + 1)^2.',
                    'options': ['x^2 + 1', 'x^2 + 2x + 1', 'x^2 - 1', '2x + 1'],
                    'correctIndex': 0,
                    'verifyEquation': {'lhs': '(x + 1)**2', 'rhs': 'x**2 + 1'},
                    'solution': {'stepByStepVi': ['Bước 1: Khai triển.']},
                },
                False,
                'SYMPY_EQUIVALENCE_FAILED',
            ),
            (
                'unsafe_ast_injection',
                'TOAN',
                {
                    'questionFormat': 'MULTIPLE_CHOICE',
                    'stem': 'Biểu thức thử nghiệm an toàn.',
                    'options': ['1', '2', '3', '4'],
                    'correctIndex': 0,
                    'verifyEquation': {'lhs': "__import__('os').system('echo 1')", 'rhs': '1'},
                    'solution': {'stepByStepVi': ['Bước 1: Kiểm tra.']},
                },
                False,
                'SYMPY_EQUIVALENCE_FAILED',
            ),
            (
                'expected_numeric_mismatch',
                'VAT_LY',
                {
                    'questionFormat': 'SHORT_ANSWER',
                    'stem': 'Tính lực từ khi B = 0,5 T, I = 2 A, L = 1 m.',
                    'shortAnswer': {'canonical': '9', 'roundingRuleVi': 'Điền số nguyên (N).'},
                    'verifyEquation': {'lhs': '0.5 * 2 * 1', 'rhs': '1', 'expectedNumeric': 1},
                    'solution': {'stepByStepVi': ['Bước 1: F = BIL = 1 N.']},
                },
                False,
                'SYMPY_EQUIVALENCE_FAILED',
            ),
            (
                'verify_expressions_list_reject',
                'HOA_HOC',
                {
                    'questionFormat': 'SHORT_ANSWER',
                    'stem': 'Tính số mol khi m = 18 g, M = 18 g/mol.',
                    'shortAnswer': {'canonical': '1', 'roundingRuleVi': 'Điền số nguyên (mol).'},
                    'verifyExpressions': [{'lhs': '18 / 18', 'rhs': '2'}],
                    'solution': {'stepByStepVi': ['Bước 1: n = m/M = 1 mol.']},
                },
                False,
                'SYMPY_EQUIVALENCE_FAILED',
            ),
        ]
        sympy_passed = 0
        sympy_details: list[dict[str, Any]] = []
        for name, subj, payload, expected_pass, expected_code in sympy_cases:
            v = verify_question_dual_pass(payload, subject_code=subj, strict_image_honesty=False)
            ok_case = (
                v.symbolic_checked is True
                and v.passed == expected_pass
                and (expected_code is None or expected_code in v.error_codes)
            )
            if ok_case:
                sympy_passed += 1
            sympy_details.append({
                'case': name,
                'ok': ok_case,
                'passed': v.passed,
                'symbolicChecked': v.symbolic_checked,
                'codes': v.error_codes,
            })

        # 4. Adversarial Science rejection tests
        science_cases = [
            ('neg_kelvin', 'VAT_LY', {'questionFormat': 'MCQ_4', 'stem': 'Khí có nhiệt độ T = -20 K.', 'options': ['A', 'B', 'C', 'D'], 'solution': {'stepByStepVi': ['x']}}, False),
            ('bad_efficiency_phys', 'VAT_LY', {'questionFormat': 'MCQ_4', 'stem': 'Động cơ có hiệu suất = 140%.', 'options': ['A', 'B', 'C', 'D'], 'solution': {'stepByStepVi': ['x']}}, False),
            ('chem_in_physics', 'VAT_LY', {'questionFormat': 'MCQ_4', 'stem': 'Phản ứng tráng bạc của glucose tạo Ag.', 'options': ['1', '2', '3', '4'], 'solution': {'stepByStepVi': ['x']}}, False),
            ('bad_ph_chem', 'HOA_HOC', {'questionFormat': 'MCQ_4', 'stem': 'Dung dịch loãng có pH = 17.', 'options': ['A', 'B', 'C', 'D'], 'solution': {'stepByStepVi': ['x']}}, False),
            ('phys_in_chem', 'HOA_HOC', {'questionFormat': 'MCQ_4', 'stem': 'Tính từ thông cực đại qua khung dây.', 'options': ['1', '2', '3', '4'], 'solution': {'stepByStepVi': ['x']}}, False),
            ('first_law_wrong_sign', 'VAT_LY', {'questionFormat': 'MCQ_4', 'stem': 'Khí nhận nhiệt và sinh công.', 'options': ['1 J', '2 J', '3 J', '4 J'], 'solution': {'stepByStepVi': ['Áp dụng ΔU = Q + A, hệ sinh công có A = +200 J.']}}, False),
        ]
        science_rejected_ok = 0
        for _name, subj, payload, expected_ok in science_cases:
            ok_sci, _reason, _tags = verify_science_item(payload, subj)
            if ok_sci == expected_ok:
                science_rejected_ok += 1

        # 5. Diagram accuracy checks
        diagram_cases = [
            ('hoa_rejects_heating', {'subject': 'HOA_HOC', 'stem': 'Đun nóng nước', 'diagramSpec': {'kind': 'heating_curve', 'params': {'tStart': 20}}}, lambda r: r is None),
            ('cncn_rejects_ph', {'subject': 'CONG_NGHE_CN', 'stem': 'Đất pH = 4,2', 'diagramSpec': {'kind': 'ph_scale_bar', 'params': {'phValue': 4.2}}}, lambda r: r is None),
            ('cnnn_rejects_3p', {'subject': 'CONG_NGHE_NN', 'stem': 'Mạch 3 pha nối sao', 'diagramSpec': {'kind': 'three_phase_circuit', 'params': {'connection': 'star'}}}, lambda r: r is None),
            ('toan_no_spurious_exp', {'subject': 'TOAN', 'stem': 'Giải phương trình 2^x = 8.'}, lambda r: r is None),
            ('toan_frac_cubic_bbt', {'subject': 'TOAN', 'stem': r'Lập bảng biến thiên của hàm số $y = \frac{1}{3}x^3 - x^2 + 2$.'}, lambda r: r is not None and r['kind'] == 'variation_table' and r['params']['x2'] == '2'),
            ('ly_harmonic_cos_phase', {'subject': 'VAT_LY', 'stem': r'Vật dao động điều hòa $x = 4\cos(2\pi t + \frac{\pi}{3})$ (cm).'}, lambda r: r is not None and r['kind'] == 'harmonic_wave' and abs(r['params']['phaseRad'] - 1.0472) < 0.01),
            ('hoa_electrochem_cell', {'subject': 'HOA_HOC', 'stem': 'Pin điện hóa có E°_Zn2+/Zn = -0,76 V và E°_Cu2+/Cu = +0,34 V.'}, lambda r: r is not None and r['kind'] == 'electrochem_cell'),
            ('toan_pyramid_sb', {'subject': 'TOAN', 'stem': 'Cho hình chóp S.ABCD có SB ⊥ (ABCD), SB = 2a, AB = a,'}, lambda r: r is not None and r['kind'] == 'space_pyramid' and r['params']['perpTarget'] == 'B'),
        ]
        diagram_passed = 0
        for _name, doc, pred in diagram_cases:
            res = infer_question_diagram_spec(doc)
            if pred(res):
                diagram_passed += 1

        # 6. Adaptive Elo + circadian zero-jargon verification
        rec_out = record_adaptive_attempt(
            db,
            user_id='eval_adaptive_u1',
            subject_code='TOAN',
            topic_code='khao_sat_ham_so',
            question_format='TRUE_FALSE',
            is_correct=True,
            difficulty_tier=2,
            response_ms=9000,
            hint_count=0,
            local_hour=21,
            part2_sub_items=[
                {'key': 'a', 'stability': 30.0, 'elapsedDays': 1.0},
                {'key': 'b', 'stability': 30.0, 'elapsedDays': 1.0},
                {'key': 'c', 'stability': 30.0, 'elapsedDays': 1.0},
                {'key': 'd', 'stability': 0.5, 'elapsedDays': 10.0},
            ],
        )
        prof_out = get_adaptive_profile(db, user_id='eval_adaptive_u1', subject_code='TOAN', local_hour=22)
        adaptive_text = ' '.join(_collect_strings([rec_out, prof_out]))
        adaptive_jargon_m = BANNED_STUDENT_JARGON_RE.search(adaptive_text)
        if adaptive_jargon_m:
            jargon_hits.append(f'adaptive_elo:{adaptive_jargon_m.group(0)}')

        evening_coffee_violations = 0
        for hr in (20, 21, 22, 23, 0, 1, 2, 3, 4):
            _tip, drink = khoi_pace_and_drink_vi(local_hour=hr)
            if any(c in drink.lower() for c in COFFEE_RE_TERMS):
                evening_coffee_violations += 1

        report = {
            'schemaVersion': 't222-eval-v1',
            'generatedAt': datetime.now(timezone.utc).isoformat(),
            'summary': {
                'subjectsCovered': len(ALL_12_SUBJECTS),
                'itemsEvaluated12Subjects': total_items_12,
                'verifierPassRate12Subjects': round(passed_items_12 / max(1, total_items_12), 4),
                'verifierMetaCoverage': round(verifier_meta_present / max(1, total_items_12), 4),
                'branchLeaks': branch_leaks,
                'sympyAdversarialAccuracy': round(sympy_passed / len(sympy_cases), 4),
                'sympyAdversarialPassed': sympy_passed,
                'sympyAdversarialTotal': len(sympy_cases),
                'scienceRejectionAccuracy': round(science_rejected_ok / len(science_cases), 4),
                'scienceRejectionPassed': science_rejected_ok,
                'scienceRejectionTotal': len(science_cases),
                'diagramAccuracy': round(diagram_passed / len(diagram_cases), 4),
                'diagramPassed': diagram_passed,
                'diagramTotal': len(diagram_cases),
                'boss30CongNgheCnMaxTopic': boss_30_results['CONG_NGHE_CN']['topTopicCount'],
                'boss30VatLyUnique': boss_30_results['VAT_LY']['unique'],
                'boss30VatLyExhaustedWarnings': exhausted_by_subj['VAT_LY'],
                'boss30CongNgheCnExhaustedWarnings': exhausted_by_subj['CONG_NGHE_CN'],
                'bannedJargonCount': len(jargon_hits),
                'bannedJargonHits': jargon_hits,
                'eveningCoffeeViolations': evening_coffee_violations,
                'part2CliffBoostVerified': bool(rec_out.get('cliffBoostActive')),
            },
            'subjects12': subject_results,
            'boss30': boss_30_results,
            'sympyAdversarialCases': sympy_details,
        }
        return report
    finally:
        qg_logger.removeHandler(handler)
        db.close()
        eng.dispose()


def main() -> int:
    report = run_eval()
    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT_PATH.write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(json.dumps(report['summary'], ensure_ascii=False, indent=2))
    s = report['summary']
    failed = (
        s['subjectsCovered'] != 12
        or s['verifierPassRate12Subjects'] < 1.0
        or s['verifierMetaCoverage'] < 1.0
        or s['branchLeaks'] > 0
        or s['sympyAdversarialAccuracy'] < 1.0
        or s['scienceRejectionAccuracy'] < 1.0
        or s['diagramAccuracy'] < 1.0
        or s['boss30CongNgheCnMaxTopic'] > 15
        or s['boss30VatLyUnique'] < 30
        or s['boss30VatLyExhaustedWarnings'] > 0
        or s['boss30CongNgheCnExhaustedWarnings'] > 0
        or s['bannedJargonCount'] > 0
        or s['eveningCoffeeViolations'] > 0
        or not s['part2CliffBoostVerified']
    )
    return 1 if failed else 0


if __name__ == '__main__':
    raise SystemExit(main())
