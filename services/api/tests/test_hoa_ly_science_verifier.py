from __future__ import annotations

import json
from pathlib import Path
import sqlite3
import sys

ROOT = Path(__file__).resolve().parents[3]
if str(ROOT / 'services' / 'api') not in sys.path:
    sys.path.insert(0, str(ROOT / 'services' / 'api'))

from app.services.question_generator import (
    get_qd764_subject_spec,
    validate_qd764_question_payload,
)
from app.services.science_verifier import (
    format_pitfall_prompt_block,
    format_verified_fewshot_block,
    verify_chemistry_item,
    verify_physics_item,
)


def test_physics_verifier_catches_impossible_values_and_sign_errors() -> None:
    bad_kelvin = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Khí lí tưởng có nhiệt độ T = -50 K.',
        'options': ['1 J', '2 J', '3 J', '4 J'],
        'solution': {'stepByStepVi': ['Bước 1: Đọc dữ kiện.', 'Bước 2: Kết luận.']},
    }
    ok, _, tags = verify_physics_item(bad_kelvin)
    assert not ok and 'physics_neg_kelvin' in tags

    bad_eff = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Động cơ có hiệu suất = 120%.',
        'options': ['10 J', '20 J', '30 J', '40 J'],
        'solution': {'stepByStepVi': ['Bước 1: Tính.', 'Bước 2: Xong.']},
    }
    ok, _, tags = verify_physics_item(bad_eff)
    assert not ok and 'physics_bad_efficiency' in tags

    bad_sign = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Khí nhận nhiệt 100 J và sinh công 40 J.',
        'options': ['60 J', '140 J', '40 J', '100 J'],
        'solution': {
            'coreMethodVi': 'ΔU = Q + A',
            'stepByStepVi': [
                'Bước 1: Hệ sinh công nên A = +40 J.',
                'Bước 2: ΔU = 140 J.',
            ],
        },
    }
    ok, _, tags = verify_physics_item(bad_sign)
    assert not ok and 'first_law_sign' in tags

    bad_unit = {
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Tính nhiệt lượng cần đun nóng 2 kg nước tăng thêm 10°C.',
        'shortAnswer': {'canonical': '84', 'roundingRuleVi': 'Ghi số nguyên.'},
        'solution': {'stepByStepVi': ['Bước 1: Tính.', 'Bước 2: 84.']},
    }
    # stem has °C, ok; test one without any unit
    bad_unit_strict = {
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Tính áp suất khối khí bằng bao nhiêu?',
        'shortAnswer': {'canonical': '5', 'roundingRuleVi': 'Ghi số nguyên.'},
        'solution': {'stepByStepVi': ['Bước 1: Tính.', 'Bước 2: 5.']},
    }
    ok, _, tags = verify_physics_item(bad_unit_strict)
    assert not ok and 'unit_missing' in tags
    assert verify_physics_item(bad_unit)[0] is True


def test_chemistry_verifier_catches_ph_yield_iupac_and_hydrolysis() -> None:
    bad_ph = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Dung dịch acid loãng có pH = 16.',
        'options': ['1', '2', '3', '4'],
        'solution': {'stepByStepVi': ['Bước 1: Sai.', 'Bước 2: Sai.']},
    }
    ok, _, tags = verify_chemistry_item(bad_ph)
    assert not ok and 'chem_bad_ph' in tags

    bad_yield = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Phản ứng đạt hiệu suất = 115%.',
        'options': ['1 g', '2 g', '3 g', '4 g'],
        'solution': {'stepByStepVi': ['Bước 1: Sai.', 'Bước 2: Sai.']},
    }
    ok, _, tags = verify_chemistry_item(bad_yield)
    assert not ok and 'chem_bad_yield' in tags

    legacy = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Thủy phân saccarozơ thu được dung dịch chứa glucozơ.',
        'options': ['A', 'B', 'C', 'D'],
        'solution': {'stepByStepVi': ['Bước 1: Phản ứng.', 'Bước 2: Chọn.']},
    }
    ok_strict, _, tags = verify_chemistry_item(legacy, strict_iupac=True)
    assert not ok_strict and 'iupac_legacy' in tags

    bad_hyd = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Thủy phân ester trong dung dịch NaOH.',
        'options': ['A', 'B', 'C', 'D'],
        'solution': {'stepByStepVi': ['Bước 1: Thủy phân ester trong môi trường kiềm là phản ứng thuận nghịch.', 'Bước 2: Kết luận.']},
    }
    ok, _, tags = verify_chemistry_item(bad_hyd)
    assert not ok and 'chem_wrong_hydrolysis' in tags


def test_cross_subject_hallucination_guards() -> None:
    chem_in_physics = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Một phân tử saccharose (đồng phân của glucose) có khối lượng là 180 u.',
        'options': ['1 J', '2 J', '3 J', '4 J'],
        'solution': {'stepByStepVi': ['Bước 1: Sai.', 'Bước 2: Sai.']},
    }
    ok, _, tags = verify_physics_item(chem_in_physics)
    assert not ok and 'cross_subject_hallucination' in tags

    physics_in_chem = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Tính độ hụt khối và từ thông của phản ứng ester.',
        'options': ['1 g', '2 g', '3 g', '4 g'],
        'solution': {'stepByStepVi': ['Bước 1: Sai.', 'Bước 2: Sai.']},
    }
    ok, _, tags = verify_chemistry_item(physics_in_chem)
    assert not ok and 'cross_subject_hallucination' in tags

    # Audit regressions caught from real mindclock-hoa-ly:v2 24-slot run
    biuret_bad = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Một phân tử amine có khả năng tạo phức màu tím với Cu(OH)₂ trong phản ứng biuret.',
        'options': ['A', 'B', 'C', 'D'],
        'solution': {'stepByStepVi': ['Bước 1: Xét.', 'Bước 2: Chọn.']},
    }
    ok, _, tags = verify_chemistry_item(biuret_bad)
    assert not ok and 'chem_biuret_hallucination' in tags

    leaked_opts = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Chất nào sau đây không tráng bạc?\nA. Glucose\nB. Fructose\nC. Starch\nD. Cellulose',
        'options': ['Glucose', 'Fructose', 'Starch', 'Cellulose'],
        'solution': {'stepByStepVi': ['Bước 1: Xét.', 'Bước 2: Chọn.']},
    }
    ok, _, tags = verify_chemistry_item(leaked_opts)
    assert not ok and 'choices_leaked_in_stem' in tags


def test_question_generator_wires_science_verifier_and_pitfalls() -> None:
    bad_item = {
        'subject': 'HOA_HOC',
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Dung dịch base có pH = 18 trong nước.',
        'options': ['1', '2', '3', '4'],
        'correctIndex': 0,
        'optionDiagnosticsVi': ['Chính xác: 1', 'Lỗi: 2', 'Lỗi: 3', 'Lỗi: 4'],
        'solution': {'stepByStepVi': ['Bước 1: Xét.', 'Bước 2: Kết quả = 1']},
    }
    ok, reason = validate_qd764_question_payload(bad_item, subject_spec=get_qd764_subject_spec('HOA_HOC'))
    assert not ok and 'pH' in reason

    blk = format_pitfall_prompt_block('VAT_LY', 'khi_ly_tuong', limit=2)
    assert 'Kelvin' in blk


def test_verified_fewshots_json_all_pass_strict_gates() -> None:
    path = ROOT / 'services' / 'api' / 'app' / 'data' / 'hoa_ly_verified_fewshots.json'
    assert path.is_file(), 'hoa_ly_verified_fewshots.json must exist'
    payload = json.loads(path.read_text(encoding='utf-8'))
    items = payload['items']
    assert len(items) == 24
    for row in items:
        subj = row['subject']
        ok_q, msg_q = validate_qd764_question_payload(row, subject_spec=get_qd764_subject_spec(subj))
        ok_s, msg_s, _ = (
            verify_physics_item(row) if subj == 'VAT_LY' else verify_chemistry_item(row, strict_iupac=True)
        )
        assert ok_q, f"{row['fewshotId']} failed qd764: {msg_q}"
        assert ok_s, f"{row['fewshotId']} failed science: {msg_s}"

    fs_blk = format_verified_fewshot_block('HOA_HOC', topic_id='este_lipid', q_format='MULTIPLE_CHOICE')
    assert 'CH₃COOC₂H₅' in fs_blk and 'RCOOR′' in fs_blk


def test_local_sqlite_bank_schema_if_present() -> None:
    db_path = ROOT / 'data' / 'research' / 'raw' / 'hoa_ly_exam_bank.sqlite'
    if not db_path.is_file():
        return
    conn = sqlite3.connect(db_path)
    try:
        tables = {r[0] for r in conn.execute("SELECT name FROM sqlite_master WHERE type='table'").fetchall()}
        assert {'source_files', 'exam_sections', 'raw_items', 'formula_notes', 'distilled_templates', 'verified_fewshots', 'model_benchmark_runs'}.issubset(tables)
        assert conn.execute('SELECT COUNT(*) FROM verified_fewshots').fetchone()[0] >= 24
        assert conn.execute('SELECT COUNT(*) FROM raw_items WHERE never_serve_verbatim = 0').fetchone()[0] == 0
        assert conn.execute('SELECT COUNT(*) FROM formula_notes').fetchone()[0] >= 10
        assert conn.execute('SELECT COUNT(*) FROM distilled_templates').fetchone()[0] >= 19000
    finally:
        conn.close()


def test_four_new_parametric_diagram_specs_match_problem_numbers() -> None:
    from app.services.diagram_spec_service import infer_question_diagram_spec

    # 1. pv_diagram (isothermal Boyle with askP2 anti-spoiler)
    q_pv = {
        'subject': 'VAT_LY',
        'stem': 'Nén đẳng nhiệt lượng khí từ thể tích 6 L xuống còn 2 L. Áp suất ban đầu là 1 atm thì áp suất sau khi nén bằng bao nhiêu?',
    }
    sp_pv = infer_question_diagram_spec(q_pv)
    assert sp_pv is not None and sp_pv['kind'] == 'pv_diagram'
    assert sp_pv['params']['process'] == 'isothermal'
    assert sp_pv['params']['p1'] == 1.0 and sp_pv['params']['v1'] == 6.0 and sp_pv['params']['v2'] == 2.0
    assert sp_pv['params']['askP2'] is True and sp_pv['params']['p2'] is None

    # 2. heating_curve
    q_hc = {
        'subject': 'VAT_LY',
        'stem': 'Đun nóng 2 kg nước từ 25°C lên 100°C rồi hóa hơi hoàn toàn ở 100°C.',
    }
    sp_hc = infer_question_diagram_spec(q_hc)
    assert sp_hc is not None and sp_hc['kind'] == 'heating_curve'
    assert sp_hc['params']['mKg'] == 2.0 and sp_hc['params']['tStart'] == 25.0 and sp_hc['params']['hasBoiling'] is True

    # 3. magnetic_loop (plane angle -> alpha = 90 - beta)
    q_ml = {
        'subject': 'VAT_LY',
        'stem': 'Khung dây phẳng diện tích S = 0,04 m² đặt trong từ trường đều B = 0,5 T sao cho đường sức hợp với mặt phẳng khung dây góc 30°. Từ thông qua khung bằng:',
    }
    sp_ml = infer_question_diagram_spec(q_ml)
    assert sp_ml is not None and sp_ml['kind'] == 'magnetic_loop'
    assert sp_ml['params']['bVal'] == 0.5 and sp_ml['params']['sVal'] == 0.04
    assert sp_ml['params']['givenDeg'] == 30.0 and sp_ml['params']['alphaDeg'] == 60.0
    assert sp_ml['params']['angleRef'] == 'plane'

    # 4. electrochem_cell (anode < cathode sorted + anti-spoiler hideEmf)
    q_ec = {
        'subject': 'HOA_HOC',
        'stem': 'Cho E°(Cu²⁺/Cu) = +0,34 V và E°(Zn²⁺/Zn) = −0,76 V. Suất điện động chuẩn của pin điện hóa Zn–Cu bằng:',
    }
    sp_ec = infer_question_diagram_spec(q_ec)
    assert sp_ec is not None and sp_ec['kind'] == 'electrochem_cell'
    assert sp_ec['params']['anodeMetal'] == 'Zn' and sp_ec['params']['anodePot'] == -0.76
    assert sp_ec['params']['cathodeMetal'] == 'Cu' and sp_ec['params']['cathodePot'] == 0.34
    assert sp_ec['params']['hideEmf'] is True

    # Cross-subject guard: Chemistry stem must NOT produce pv_diagram/magnetic_loop
    q_wrong = {'subject': 'HOA_HOC', 'stem': 'Xà phòng hóa 8,8 g ethyl acetate trong NaOH ở 25°C.'}
    assert infer_question_diagram_spec(q_wrong) is None


def test_t209_dynamic_backup_hoa_ly_tf4_has_self_contained_stem_and_no_generic_eff() -> None:
    from app.services.vnhsge_dynamic_backup import build_diverse_vnhsge_backup_question

    for subj, topic_id, topic_vi in [
        ('HOA_HOC', 'carbohydrate', 'Carbohydrate (Glucose, Fructose, Saccharose)'),
        ('VAT_LY', 'khi_ly_tuong', 'Khí lí tưởng & Định luật Boyle'),
    ]:
        for seed in range(8):
            item = build_diverse_vnhsge_backup_question(
                subject=subj,
                grade='Lớp 12',
                topic=topic_id,
                topic_title_vi=topic_vi,
                q_format='TRUE_FALSE',
                exam_year=2026,
                seed_nonce=seed,
                slot_index=seed,
            )
            stem = str(item.get('stem') or '')
            blob = f"{item.get('contextPassageVi') or ''} {stem}"
            assert 'cân bằng hệ thống' not in blob.lower()
            assert 'phần giá trị hữu ích' not in str(item.get('statements')).lower()
            assert len(stem) >= 80
            assert any(ch.isdigit() for ch in stem)
            assert len(item['statements']) == 4
