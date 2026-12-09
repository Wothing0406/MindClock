from __future__ import annotations

from app.services.question_generator import (
    compute_question_concept_signature,
    generate_exam_or_practice_set,
    grade_and_explain_submission,
    infer_question_diagram_spec,
    sanitize_student_question_doc,
    validate_qd764_question_payload,
    get_qd764_subject_spec,
)


class _DummyStore:
    def query_documents(self, *args, **kwargs):
        return []

    def get_document(self, *args, **kwargs):
        return None

    def set_document(self, *args, **kwargs):
        return None


def test_t170_rejects_unconstrained_optimization_and_reconciles_wrong_correct_index():
    toan_spec = get_qd764_subject_spec('TOAN')

    # 1. Exact bug from Screenshot 2 & 3: cylinder + cone with fixed H = 6 and free symbolic R (no surface/sphere constraint!)
    broken_tank = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'contextPassageVi': (
            'Trong dự án thiết kế hệ thống trữ nước, các kỹ sư tối ưu hóa bồn chứa nước gồm một phần hình trụ '
            'kết hợp với một phần phía trên là hình nón tròn xoay có chung bán kính đáy R (mét). '
            'Tổng chiều cao của bồn chứa được cố định là H = 6 mét (trụ cao h mét, nón cao 6 - h mét).'
        ),
        'stem': 'Biết thể tích V của bồn chứa đạt giá trị lớn nhất khi chiều cao phần hình trụ bằng bao nhiêu mét?',
        'options': ['2', '3', '4', '5'],
        'correctIndex': 0,
        'optionDiagnosticsVi': ['Sai', 'Sai', 'Chính xác: h = 4.', 'Sai'],
        'solution': {
            'coreMethodVi': 'Khảo sát đạo hàm thể tích.',
            'stepByStepVi': [
                'Bước 1: V_trụ = πR²h và V_nón = (1/3)πR²(6 - h).',
                'Bước 2: Rút gọn biểu thức thể tích V(h) theo h và R, sau đó khảo sát đạo hàm V\'(h) trên khoảng cho phép để tìm cực đại.',
                'Bước 3: Giải phương trình V\'(h) = 0 để tìm h = 4.',
            ],
        },
    }
    ok_bad, reason_bad = validate_qd764_question_payload(broken_tank, subject_spec=toan_spec)
    assert not ok_bad
    assert 'thiếu dữ liệu' in reason_bad.lower() or 'tối ưu' in reason_bad.lower()

    # 2. Valid constrained math question where LLM accidentally left correctIndex=0 even though answer 12 is at index 2
    valid_but_shifted_idx = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'contextPassageVi': '',
        'stem': 'Hệ số góc của tiếp tuyến với đồ thị hàm số y = x³ - 3x + 2 tại điểm có hoành độ x₀ = 2 bằng:',
        'options': ['4', '6', '9', '12'],
        'correctIndex': 0,
        'optionDiagnosticsVi': [
            'Lỗi thay x₀ vào y thay vì y\'.',
            'Lỗi tính đạo hàm thiếu hệ số 3.',
            'Chính xác: y\'(2) = 3·2² - 3 = 9.',
            'Lỗi cộng thay vì trừ hệ số 3.',
        ],
        'solution': {
            'coreMethodVi': 'Tính đạo hàm tại tiếp điểm.',
            'stepByStepVi': [
                'Bước 1: Tính y\' = 3x² - 3.',
                'Bước 2: Thay x = 2 được k = y\'(2) = 3·4 - 3 = 9.',
            ],
        },
    }
    ok_fix, _ = validate_qd764_question_payload(valid_but_shifted_idx, subject_spec=toan_spec)
    assert ok_fix
    assert valid_but_shifted_idx['correctIndex'] == 2


def test_t170_diagram_spec_never_puts_oxyz_on_cylinder_cone_and_extracts_real_data():
    # Exact Screenshot 4 scenario: Cylinder + Cone problem tagged with Oxyz topicTitleVi!
    tank_doc = {
        'subject': 'TOAN',
        'topic': 'vecto_khong_gian_oxyz',
        'topicTitleVi': 'Vectơ và hệ trục tọa độ trong không gian Oxyz',
        'contextPassageVi': (
            'Một cơ sở cơ khí nhận thiết kế các bồn chứa nước công nghiệp gồm một phần dạng hình trụ tròn xoay '
            'có bán kính đáy r (mét) và chiều cao h (mét), phía trên gắn liền với một phần dạng hình nón '
            'có cùng bán kính đáy r và chiều cao bằng r. Tổng diện tích bề mặt vật liệu sử dụng (tính cả mặt đáy dưới) là 120π mét vuông.'
        ),
        'stem': 'Để thiết kế bồn chứa đạt thể tích lớn nhất, bán kính đáy r của bồn chứa phải bằng bao nhiêu mét?',
        # Even if an old cached row had legacy generic space_oxyz without params, sanitize_student_question_doc must fix it!
        'diagramSpec': {
            'kind': 'space_oxyz',
            'titleVi': 'Minh họa hệ trục tọa độ không gian Oxyz',
            'labels': ['O', 'x', 'y', 'z', 'M(x;y;z)'],
        },
    }
    cleaned = sanitize_student_question_doc(tank_doc)
    spec = cleaned['diagramSpec']
    assert spec is not None
    assert spec['kind'] == 'cylinder_cone'
    assert spec['params']['hasCylinder'] is True
    assert spec['params']['hasCone'] is True
    assert '120π' in spec['params']['constraintLabel']

    # Real Oxyz problem with explicit coordinates M(1; 2; 3) and A(2; 1; 5)
    oxyz_doc = {
        'subject': 'TOAN',
        'stem': 'Trong không gian Oxyz, cho điểm M(1; 2; 3) và đường thẳng Δ đi qua điểm A(2; 1; 5). Tính khoảng cách.',
    }
    oxyz_spec = infer_question_diagram_spec(oxyz_doc)
    assert oxyz_spec is not None
    assert oxyz_spec['kind'] == 'space_oxyz'
    pt_labels = [p['label'] for p in oxyz_spec['params']['points']]
    assert 'M(1; 2; 3)' in pt_labels
    assert 'A(2; 1; 5)' in pt_labels

    # Pure algebra / probability question without geometry -> NO spurious diagram!
    prob_doc = {
        'subject': 'TOAN',
        'topic': 'vecto_khong_gian_oxyz',
        'topicTitleVi': 'Mặt phẳng và không gian',
        'stem': 'Một nhà máy có hai dây chuyền sản xuất linh kiện với tỷ lệ lỗi 2% và 5%. Tính xác suất gặp linh kiện lỗi.',
    }
    assert infer_question_diagram_spec(prob_doc) is None


def test_t170_12_and_22_question_exam_has_zero_duplicate_archetypes():
    store = _DummyStore()
    bundle = generate_exam_or_practice_set(
        store,  # type: ignore[arg-type]
        subject='TOAN',
        grade='Lớp 12',
        question_count=22,
        prefer_live_gemini=False,
    )
    qs = bundle['questions']
    assert len(qs) == 22
    stems = [q['stem'] for q in qs]
    assert len(set(stems)) == 22
    # Ensure at most 1 cylinder/cone tank question and diverse concept signatures across 22 questions
    concept_sigs = [
        compute_question_concept_signature(q.get('stem', ''), q.get('contextPassageVi', ''))
        for q in qs
    ]
    assert concept_sigs.count('geom_tank_cylinder_cone') <= 1
    assert len(set(concept_sigs)) >= 15


def test_t170_grading_handles_null_true_false_and_short_answer_numeric_equivalence():
    store = _DummyStore()
    tf_doc = {
        'questionId': 'gq_tf_1',
        'subject': 'TOAN',
        'questionFormat': 'TRUE_FALSE',
        'stem': 'Xét 4 mệnh đề:',
        'statements': [
            {'key': 'a', 'textVi': 'Mệnh đề a', 'isTrue': True, 'explanationVi': 'a) Đúng.'},
            {'key': 'b', 'textVi': 'Mệnh đề b', 'isTrue': False, 'explanationVi': 'b) Sai.'},
            {'key': 'c', 'textVi': 'Mệnh đề c', 'isTrue': True, 'explanationVi': 'c) Đúng.'},
            {'key': 'd', 'textVi': 'Mệnh đề d', 'isTrue': False, 'explanationVi': 'd) Sai.'},
        ],
        'solution': {'stepByStepVi': ['Bước 1: Tính a, b.', 'Bước 2: Tính c, d.']},
    }
    # All 4 unanswered [None, None, None, None] MUST score 0.0 points (NOT 2/4 = 0.25 from False==False!)
    rev_empty = grade_and_explain_submission(
        store,  # type: ignore[arg-type]
        question_doc=tf_doc,
        true_false_choices=[None, None, None, None],
    )
    assert rev_empty['earnedPoints'] == 0.0
    assert rev_empty['isCorrect'] is False
    assert 'bỏ trống' in rev_empty['studentAnswerVi']
    assert '\n' in rev_empty['explanationVi']
    assert '.,Bước' not in rev_empty['explanationVi']

    sa_doc = {
        'questionId': 'gq_sa_1',
        'subject': 'TOAN',
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Tính bán kính tối ưu r (mét):',
        'shortAnswer': {'canonical': '4', 'acceptedVariants': ['4'], 'roundingRuleVi': 'Số nguyên.'},
        'solution': {'stepByStepVi': ['Bước 1: V\'(r) = 0.', 'Bước 2: r = 4.']},
    }
    for accepted_input in ('4', '4,0', '4.0', '4 m'):
        rev_sa = grade_and_explain_submission(
            store,  # type: ignore[arg-type]
            question_doc=sa_doc,
            short_answer_text=accepted_input,
        )
        assert rev_sa['isCorrect'] is True, f'Expected {accepted_input} to be graded correct'


def test_t171_parametric_latex_diagram_specs_match_problem_geometry_and_equations():
    # 1. Rational function graph: exact asymptotes x = 1, y = 2 in LaTeX
    rat_doc = {
        'subject': 'TOAN',
        'stem': r'Cho hàm số $y = \frac{2x - 1}{x - 1}$ có đồ thị $(C)$ như hình vẽ. Tổng khoảng cách đến hai tiệm cận bằng:',
    }
    rat_spec = infer_question_diagram_spec(rat_doc)
    assert rat_spec is not None
    assert rat_spec['kind'] == 'function_graph'
    assert rat_spec['params']['graphType'] == 'rational'
    assert rat_spec['params']['xAsym'] == 1.0
    assert rat_spec['params']['yAsym'] == 2.0
    assert rat_spec['params']['xAsymTex'] == '$x = 1$'
    assert rat_spec['params']['yAsymTex'] == '$y = 2$'

    # 2. Space pyramid SA ⊥ (ABCD) vs regular pyramid SO ⊥ (ABCD)
    pyr_sa = infer_question_diagram_spec({
        'subject': 'TOAN',
        'stem': 'Cho hình chóp S.ABCD có đáy ABCD là hình vuông cạnh a, cạnh bên SA vuông góc với mặt phẳng đáy và SA = 2a.',
    })
    assert pyr_sa is not None
    assert pyr_sa['kind'] == 'space_pyramid'
    assert pyr_sa['params']['baseVertices'] == ['A', 'B', 'C', 'D']
    assert pyr_sa['params']['perpTarget'] == 'A'
    assert pyr_sa['params']['altitudeTex'].startswith('$')

    pyr_reg = infer_question_diagram_spec({
        'subject': 'TOAN',
        'stem': 'Cho hình chóp tứ giác đều S.ABCD có cạnh đáy bằng a và chiều cao SO = 2a.',
    })
    assert pyr_reg is not None
    assert pyr_reg['kind'] == 'space_pyramid'
    assert pyr_reg['params']['perpTarget'] == 'O'

    # 3. Space Oxyz sphere equation extracts sphereRadius and LaTeX R = 4
    sphere_spec = infer_question_diagram_spec({
        'subject': 'TOAN',
        'stem': 'Trong không gian Oxyz, cho mặt cầu (S) có tâm I(1; 2; 3) và phương trình (x - 1)² + (y - 2)² + (z - 3)² = 16.',
    })
    assert sphere_spec is not None
    assert sphere_spec['kind'] == 'space_oxyz'
    assert sphere_spec['params']['sphereRadius'] == 4.0
    assert sphere_spec['params']['sphereRadiusTex'] == '$R = 4$'
    assert sphere_spec['params']['points'][0]['tex'].startswith('$I(')

