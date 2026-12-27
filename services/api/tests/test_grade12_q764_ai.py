from __future__ import annotations

from pathlib import Path
import json

from app.config import Settings
from app.db.models import ExamMatrix, ExamMatrixCell, User
from app.services import curriculum_catalog_service as ccs
from app.services import question_generator as qgen
from app.services.ai_system_prompts import build_exam_question_generation_prompt
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.learning_profile_service import (
    record_practice_outcome_signal,
    synthesize_subject_learning_profile,
)


def _settings(tmp_path: Path) -> Settings:
    return Settings(
        database_url=f'sqlite:///{(tmp_path / "g12.db").as_posix()}',
        gemini_mock_mode=True,
        gemini_api_key='',
    )


def test_qd764_exact_part_counts_all_12_subjects() -> None:
    expected = {
        'TOAN': (12, 4, 6),
        'VAT_LY': (18, 4, 6),
        'HOA_HOC': (18, 4, 6),
        'SINH_HOC': (18, 4, 6),
        'DIA_LY': (18, 4, 6),
        'LICH_SU': (24, 4, 0),
        'GDKT_PL': (24, 4, 0),
        'TIN_HOC': (24, 4, 0),
        'CONG_NGHE_CN': (24, 4, 0),
        'CONG_NGHE_NN': (24, 4, 0),
        'TIENG_ANH': (40, 0, 0),
    }
    for subj, (p1, p2, p3) in expected.items():
        spec = qgen.get_qd764_subject_spec(subj)
        slots = qgen.build_qd764_slot_formats(spec, question_count=p1 + p2 + p3)
        assert slots.count(qgen.FORMAT_MULTIPLE_CHOICE) == p1, subj
        assert slots.count(qgen.FORMAT_TRUE_FALSE) == p2, subj
        assert slots.count(qgen.FORMAT_SHORT_ANSWER) == p3, subj


def test_grade12_technology_split_has_5_chapters_and_clean_patterns() -> None:
    cn_ch = ccs.get_subject_chapters('Lớp 12', 'CONG_NGHE_CN')
    nn_ch = ccs.get_subject_chapters('Lớp 12', 'CONG_NGHE_NN')
    assert len(cn_ch) == 5
    assert len(nn_ch) == 5

    data_path = Path(__file__).resolve().parents[1] / 'app' / 'data' / 'vnhsge_distilled_patterns.json'
    data = json.loads(data_path.read_text(encoding='utf-8'))
    nn_g12 = [t for t in data['templates'] if t.get('subject') == 'CONG_NGHE_NN' and str(t.get('grade')) == '12']
    assert len(nn_g12) >= 5
    for tpl in data['templates']:
        kws = {str(k).lower() for k in (tpl.get('conceptKeywords') or [])}
        assert not (kws & {'infty', 'left', 'right', 'frac', 'mathrm'})
        assert tpl.get('cognitiveLevel') in {'NB', 'TH', 'VD', 'VDC'}


def test_cognitive_slot_plan_scales_with_mastery_and_timed_exam() -> None:
    toan_slots = qgen.build_qd764_slot_formats(qgen.get_qd764_subject_spec('TOAN'), question_count=22)
    timed = qgen.build_cognitive_slot_plan(slot_formats=toan_slots, timed_exam=True)
    assert len(timed) == 22
    assert any(x['level'] == 'NB' for x in timed)
    assert any(x['level'] == 'VDC' for x in timed)
    # Phần III luôn ở mức VD/VDC (không ra Nhận biết)
    for fmt, cog in zip(toan_slots, timed):
        if fmt == 'SHORT_ANSWER':
            assert cog['level'] in {'VD', 'VDC'}

    low_slots = ['MULTIPLE_CHOICE'] * 10
    low_plan = qgen.build_cognitive_slot_plan(slot_formats=low_slots, mastery_score=25)
    high_plan = qgen.build_cognitive_slot_plan(slot_formats=low_slots, mastery_score=90)
    assert sum(1 for x in low_plan if x['level'] == 'NB') > sum(1 for x in high_plan if x['level'] == 'NB')
    assert sum(1 for x in high_plan if x['level'] == 'VDC') > sum(1 for x in low_plan if x['level'] == 'VDC')


def test_prompt_carries_cognitive_level_archetype_and_tf_ladder() -> None:
    p = build_exam_question_generation_prompt(
        subject_label_vi='Toán',
        grade='Lớp 12',
        exam_year=2027,
        school_week=14,
        topic_title_vi='Vectơ Oxyz',
        slot_subtopics='Tích vô hướng',
        pedagogy_rule='Kiểm tra đơn vị.',
        slot_directive='Tổng hợp lực',
        daily_hint='',
        profile_block='',
        random_angle='Bối cảnh thực tế',
        real_world_context_vi='Kỹ thuật',
        q_format='TRUE_FALSE',
        ref_block='- Mẫu',
        neg_block='',
        seen_block='',
        cognitive_level='VD',
        cognitive_label_vi='Vận dụng',
        archetype_key='force_velocity_resultant_oxyz',
        archetype_desc_vi='Tổng hợp lực trong Oxyz',
        representation_vi='Bối cảnh thực tế nhiều bước',
        recent_archetypes=['box_rule_vector_decomposition'],
    )
    assert 'VD (Vận dụng)' in p
    assert 'force_velocity_resultant_oxyz' in p
    assert 'box_rule_vector_decomposition' in p
    assert '`a` = Cơ bản' in p and '`d` = Chinh phục' in p
    assert 'viết phương trình' in p.lower()
    assert 'shaded_region' in p and 'solid_cross_section' in p
    assert 'diagramSpec' in p
    assert 'batch_temp' not in p


def test_diagram_spec_infers_latex_cubic_quadratic_and_oxyz_sphere() -> None:
    from app.services.diagram_spec_service import infer_question_diagram_spec

    cubic = infer_question_diagram_spec(
        {
            'subject': 'TOAN',
            'stem': 'Tìm điểm cực trị của hàm số $y = x^3 - 3x + 2$ trên đoạn $[-2; 2]$.',
        }
    )
    assert cubic is not None and cubic['kind'] == 'variation_table'
    assert cubic['params']['x1'] == '-1' and cubic['params']['x2'] == '1'

    quad = infer_question_diagram_spec(
        {
            'subject': 'TOAN',
            'stem': 'Xét đồ thị parabol $y = x^2 - 4x + 3$. Tìm tọa độ đỉnh I.',
        }
    )
    assert quad is not None and quad['kind'] == 'function_graph'
    assert quad['params']['vertexX'] == 2.0 and quad['params']['vertexY'] == -1.0

    sph = infer_question_diagram_spec(
        {
            'subject': 'TOAN',
            'stem': 'Trong không gian Oxyz, cho mặt cầu $(x - 1)^2 + (y + 2)^2 + (z - 3)^2 = 16$. Tìm tâm và bán kính.',
        }
    )
    assert sph is not None and sph['kind'] == 'space_oxyz'
    assert sph['params']['sphereRadius'] == 4
    assert sph['params']['points'][0]['x'] == 1.0


def test_matrix_id_and_weak_archetypes_flow(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    store, session = FirestoreBankStore.from_default_engine(cfg)
    try:
        user = User(id='u_g12_test', auth_subject='u_g12_test', alias='An 12', grade_band='Lớp 12')
        session.add(user)
        matrix = ExamMatrix(
            id='mx_g12_toan',
            owner_user_id=user.id,
            subject_code='TOAN',
            grade_level='Lớp 12',
            title_vi='Ma trận giữa kì 1',
            track_key='12:TOAN',
            source_file_name='ma-tran.txt',
            status='active',
        )
        session.add(matrix)
        session.add(
            ExamMatrixCell(
                id='cell_oxyz',
                matrix_id=matrix.id,
                order_index=0,
                topic_id='vecto_khong_gian_oxyz',
                topic_title_vi='Vectơ không gian Oxyz',
                question_quota=3,
                user_confirmed=True,
            )
        )
        session.commit()

        record_practice_outcome_signal(
            store,
            session,
            user_id=user.id,
            subject_code='TOAN',
            grade_level='Lớp 12',
            topic_id='vecto_khong_gian_oxyz',
            topic_title_vi='Vectơ không gian Oxyz',
            is_correct=False,
            misconception_vi='Nhầm dấu tích vô hướng',
            archetype_key='dot_product_angle_length',
        )
        session.commit()

        profile = synthesize_subject_learning_profile(
            store, session, user_id=user.id, subject_code='TOAN', grade_level='Lớp 12'
        )
        assert 'dot_product_angle_length' in profile['weakArchetypes']

        bundle = qgen.generate_exam_or_practice_set(
            store,
            subject='TOAN',
            grade='Lớp 12',
            question_count=3,
            prefer_live_gemini=False,
            user_id=user.id,
            matrix_id=matrix.id,
            db=session,
            settings=cfg,
        )
        meta = bundle['transitionExamMeta']
        assert meta['matrixAppliedId'] == matrix.id
        assert 'dot_product_angle_length' in meta['weakArchetypeIds']
        assert meta['fallbackCount'] == 3
        assert sum(meta['cognitiveMix'].values()) == 3
        assert all(q.get('cognitiveLevel') in {'NB', 'TH', 'VD', 'VDC'} for q in bundle['questions'])
        assert all(q.get('knowledgeKind') in {'theory', 'concept_trap', 'calculation'} for q in bundle['questions'])
        assert all(q.get('knowledgeKindLabelVi') for q in bundle['questions'])
    finally:
        session.close()


def test_theory_and_calculation_interleaving_in_exam_and_morning_quiz(tmp_path: Path) -> None:
    from datetime import date, datetime, timedelta, timezone
    from app.db.models import XpLedger
    from app.services.ai_system_prompts import build_exam_question_generation_prompt
    from app.services.curriculum_catalog_service import build_knowledge_kind_plan
    from app.services.morning_deck_service import prepare_morning_micro_quiz

    # 1. Planner interleaves theory/concept_trap with calculation (never 3 calculations in a row on MCQ)
    toan_plan = build_knowledge_kind_plan(
        subject_code='TOAN',
        slot_formats=['MULTIPLE_CHOICE'] * 12,
        timed_exam=False,
        seed_key='interleave_seed_1',
    )
    assert 'theory' in toan_plan or 'concept_trap' in toan_plan
    assert 'calculation' in toan_plan
    for i in range(len(toan_plan) - 2):
        assert not (toan_plan[i] == toan_plan[i + 1] == toan_plan[i + 2] == 'calculation')
    assert toan_plan[0] in {'theory', 'concept_trap'}

    hist_plan = build_knowledge_kind_plan(
        subject_code='LICH_SU',
        slot_formats=['MULTIPLE_CHOICE'] * 10,
        timed_exam=False,
        seed_key='interleave_seed_2',
    )
    assert 'calculation' not in hist_plan

    # 2. Prompt omits heavy 2025 applied-modeling directive for theory slots
    p_theory = build_exam_question_generation_prompt(
        subject_label_vi='Toán',
        grade='Lớp 12',
        exam_year=2026,
        school_week=14,
        topic_title_vi='Khảo sát hàm số',
        slot_subtopics='Cực trị',
        pedagogy_rule='',
        slot_directive='',
        daily_hint='',
        profile_block='',
        random_angle='Góc bản chất',
        real_world_context_vi='Học tập',
        q_format='MULTIPLE_CHOICE',
        ref_block='- Mẫu',
        neg_block='',
        seen_block='',
        cognitive_level='VD',
        knowledge_kind='theory',
        knowledge_kind_rule_vi='Hỏi bản chất định lý, không bắt bấm máy.',
    )
    assert 'shaded_region' in p_theory  # schema docs remain
    assert 'ĐẶC BIỆT MÔN TOÁN (chuẩn đề ứng dụng thực tế 2025/2026' not in p_theory
    assert 'Hỏi bản chất định lý' in p_theory

    # 3. Morning alarm quiz at tier >= 2 interleaves theory/concept_trap AND calculation across days
    cfg = _settings(tmp_path)
    store, session = FirestoreBankStore.from_default_engine(cfg)
    try:
        user = User(
            id='u_morning_mix',
            auth_subject='u_morning_mix',
            alias='Quang 12',
            grade_band='Lớp 12',
            selected_subjects_json=['TOAN'],
        )
        session.add(user)
        # High XP + consecutive 10-day streak ending 2026-12-01..14 -> tier 3 on every tested day
        seen_kinds: set[str] = set()
        for d_off in range(10):
            session.add(
                XpLedger(
                    user_id=user.id,
                    source_type='alarm_session',
                    source_id=f's_{d_off}',
                    reason='challenge_correct',
                    delta=50,
                    created_at=datetime(2026, 12, 1, 0, 30, tzinfo=timezone.utc) - timedelta(days=d_off),
                )
            )
        for d_off in range(14):
            td = date(2026, 12, 1) + timedelta(days=d_off)
            if d_off > 0:
                session.add(
                    XpLedger(
                        user_id=user.id,
                        source_type='alarm_session',
                        source_id=f'fwd_{d_off}',
                        reason='challenge_correct',
                        delta=10,
                        created_at=datetime(td.year, td.month, td.day, 0, 30, tzinfo=timezone.utc),
                    )
                )
        session.commit()

        for d_off in range(14):
            q = prepare_morning_micro_quiz(
                session, user=user, target_date=date(2026, 12, 1) + timedelta(days=d_off)
            )
            assert q['tier'] == 3
            assert q['knowledgeKind'] in {'theory', 'concept_trap', 'calculation'}
            assert q['knowledgeKindLabelVi'] in {'Lí thuyết', 'Bẫy dễ nhầm', 'Tính toán'}
            seen_kinds.add(q['knowledgeKind'])
        assert 'calculation' in seen_kinds
        assert seen_kinds.intersection({'theory', 'concept_trap'}), f'No theory at tier 3: {seen_kinds}'
    finally:
        session.close()
