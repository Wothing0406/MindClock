from __future__ import annotations

import math

from app.services import diagram_spec_service as dss
from app.services import question_generator as qgen
from app.services.vnhsge_dynamic_backup import build_diverse_vnhsge_backup_question


def _simpson(fn, lo: float, hi: float, n: int = 400) -> float:
    h = (hi - lo) / n
    s = fn(lo) + fn(hi)
    for k in range(1, n):
        s += (4.0 if k % 2 == 1 else 2.0) * fn(lo + k * h)
    return s * h / 3.0


def test_2025_applied_math_archetypes_exact_and_valid() -> None:
    spec = qgen.get_qd764_subject_spec('TOAN')
    seen_archetypes: set[str] = set()
    used: set[str] = set()
    for i in range(13):
        q = build_diverse_vnhsge_backup_question(
            subject='TOAN',
            grade='Lớp 12',
            topic='nguyen_ham_tich_phan',
            topic_title_vi='Nguyên hàm & Tích phân',
            q_format='SHORT_ANSWER',
            exam_year=2027,
            seed_nonce=100 + i * 37,
            slot_index=i,
            used_archetypes=used,
        )
        ok, reason = qgen.validate_qd764_question_payload(q, subject_spec=spec)
        assert ok, f"Archetype {q.get('archetypeKey')} failed validation: {reason}"
        ak = str(q.get('archetypeKey') or '')
        seen_archetypes.add(ak)
        if ak.endswith('_2025'):
            ds = dss.infer_question_diagram_spec({**q, 'subject': 'TOAN'})
            assert isinstance(ds, dict) and ds.get('kind') in {'shaded_region', 'solid_cross_section'}, ak
            assert len(str(q['shortAnswer']['canonical'])) <= 4, ak

    for required in (
        'sa_parabol_wall_cost_2025',
        'sa_dual_parabola_eye_2025',
        'sa_square_two_parabolas_2025',
        'sa_two_cubic_ratio_2025',
        'sa_paraboloid_cup_water_2025',
        'sa_cross_section_triangle_2025',
    ):
        assert required in seen_archetypes, f'Missing 2025 archetype: {required}'


def test_simpson_cross_checks_2025_formulas() -> None:
    # 1. Dual parabola eye: c=3, h1=2, h2=1 => area = 4/3 * c * (h1+h2)
    c, h1, h2 = 3.0, 2.0, 1.0
    num_eye = _simpson(lambda x: h1 * (1 - x * x / (c * c)) - (-h2 * (1 - x * x / (c * c))), -c, c)
    assert abs(num_eye - (4.0 / 3.0) * c * (h1 + h2)) < 1e-4

    # 2. Square two parabolas: side=6 => leaf area = a^2 / 3
    a = 6.0
    num_leaf = _simpson(lambda x: math.sqrt(a * x) - (x * x) / a, 0.0, a)
    assert abs(num_leaf - (a * a) / 3.0) < 1e-3

    # 3. Equilateral triangle cross section: R=2 => V = 4*sqrt(3)/3 * R^3
    r = 2.0
    num_vol = _simpson(lambda x: math.sqrt(3.0) * (r * r - x * x), -r, r)
    assert abs(num_vol - (4.0 * math.sqrt(3.0) / 3.0) * (r ** 3)) < 1e-4


def test_rounded_short_answer_and_unit_stripping(tmp_path) -> None:
    from app.config import Settings
    from app.services.firestore_bank_store import FirestoreBankStore

    spec = qgen.get_qd764_subject_spec('TOAN')
    q = {
        'questionId': 'q_test_round_2025',
        'subject': 'TOAN',
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Tính chi phí trang trí bức tường parabol theo đơn vị triệu đồng (làm tròn hàng phần mười).',
        'shortAnswer': {
            'canonical': '12,4',
            'acceptedVariants': ['12,4', '12.4'],
            'roundingRuleVi': 'Triệu đồng, làm tròn đến hàng phần mười.',
        },
        'solution': {
            'stepByStepVi': [
                'Bước 1: Diện tích sơn xấp xỉ 3,863 m².',
                'Bước 2: Tổng chi phí khoảng 12,38 triệu đồng.',
            ],
            'keyFormulaVi': 'T = 12,38',
        },
    }
    ok, reason = qgen.validate_qd764_question_payload(q, subject_spec=spec)
    assert ok, reason

    cfg = Settings(database_url=f'sqlite:///{(tmp_path / "r.db").as_posix()}', gemini_mock_mode=True, gemini_api_key='')
    store, session = FirestoreBankStore.from_default_engine(cfg)
    try:
        res = qgen.grade_and_explain_submission(store, question_doc=q, short_answer_text='12,4 triệu đồng')
        assert res['isCorrect'] is True
    finally:
        session.close()
