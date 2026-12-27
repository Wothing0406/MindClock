from __future__ import annotations

from datetime import date
from pathlib import Path
import sys

from fastapi.testclient import TestClient
from pydantic import SecretStr

ROOT = Path(__file__).resolve().parents[3]
SCRIPTS_DIR = ROOT / 'scripts'
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))
if str(SCRIPTS_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPTS_DIR))

from app.config import Settings  # noqa: E402
from app.main import create_app  # noqa: E402
from app.services.firestore_bank_store import FirestoreBankStore  # noqa: E402
import ingest_vnhsge  # noqa: E402
import sync_curriculum_and_blueprint as sync_service  # noqa: E402
from services import quality_feedback_loop as qfl  # noqa: E402
from services import question_generator as qgen  # noqa: E402


def _settings(tmp_path: Path) -> Settings:
    return Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{tmp_path}/t136_test.db',
        gemini_api_key=SecretStr(''),
        gemini_mock_mode=True,
        local_dev_bearer_uid_fallback=True,
    )


def test_t136_ingest_vnhsge_all_subjects_as_reference_templates(tmp_path: Path) -> None:
    raw_dir = ROOT / 'data' / 'research' / 'raw' / 'vnhsge'
    cfg = _settings(tmp_path)
    store, session = FirestoreBankStore.from_default_engine(cfg)
    try:
        report = ingest_vnhsge.ingest_vnhsge_templates(
            store,
            raw_dir=raw_dir,
            limit_per_subject=5,
            allow_git_clone=False,
        )
        assert report['templatesUpserted'] >= 40
        counts = report['perSubjectCounts']
        for expected_subj in (
            'TOAN',
            'VAT_LY',
            'HOA_HOC',
            'SINH_HOC',
            'LICH_SU',
            'DIA_LY',
            'GDKT_PL',
            'TIENG_ANH',
            'NGU_VAN',
        ):
            assert counts.get(expected_subj, 0) >= 3, f'Missing templates for {expected_subj}'

        sample_docs = store.query_documents('vnhsge_templates', subject='SINH_HOC', limit=3)
        assert sample_docs
        for doc in sample_docs:
            assert doc['neverServeVerbatim'] is True
            assert doc['isReferenceOnly'] is True
            assert 'Choice' not in doc
            assert '\nA.' not in doc['structuralSkeletonVi']
    finally:
        session.close()


def test_t136_dynamic_exam_year_and_curriculum_blueprint_sync(tmp_path: Path) -> None:
    cal_dec_2026 = sync_service.compute_academic_calendar(date(2026, 12, 5))
    assert cal_dec_2026['targetExamYear'] == 2027
    assert cal_dec_2026['academicYear'] == '2026-2027'
    assert cal_dec_2026['schoolWeek'] == 14

    cal_may_2027 = sync_service.compute_academic_calendar(date(2027, 5, 10))
    assert cal_may_2027['targetExamYear'] == 2027
    assert cal_may_2027['academicYear'] == '2026-2027'

    cal_sep_2027 = sync_service.compute_academic_calendar(date(2027, 9, 12))
    assert cal_sep_2027['targetExamYear'] == 2028
    assert cal_sep_2027['schoolWeek'] == 2

    cfg = _settings(tmp_path)
    store, session = FirestoreBankStore.from_default_engine(cfg)
    try:
        pacing_doc = sync_service.sync_daily_curriculum_pacing(
            store,
            settings=cfg,
            ref_date=date(2026, 12, 5),
            enable_live_grounding=False,
        )
        assert set(pacing_doc['grades'].keys()) == {'10', '11', '12'}
        g12_math = pacing_doc['grades']['12']['TOAN']
        assert any(t['topicId'] == 'khao_sat_ham_so' for t in g12_math['studiedTopics'])
        assert any(t['topicId'] == 'vecto_khong_gian_oxyz' for t in g12_math['currentTopics'])

        bp_doc = sync_service.sync_yearly_exam_blueprint(
            store,
            settings=cfg,
            ref_date=date(2026, 12, 5),
            enable_live_grounding=False,
        )
        assert bp_doc['targetExamYear'] == 2027
        assert len(bp_doc['realWorldContexts']) >= 3
    finally:
        session.close()


def test_t136_qd764_formats_all_subject_groups_and_smart_difficulty(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    store, session = FirestoreBankStore.from_default_engine(cfg)
    try:
        sync_service.sync_daily_curriculum_pacing(
            store, settings=cfg, ref_date=date(2026, 12, 5), enable_live_grounding=False
        )
        sync_service.sync_yearly_exam_blueprint(
            store, settings=cfg, ref_date=date(2026, 12, 5), enable_live_grounding=False
        )

        # 1. Toán — Chủ đề ĐANG HỌC (Tuần 14 = Oxyz -> 7.0-8.5) vs ĐÃ HỌC (Hàm số -> 8.5-9.5+)
        math_cur = qgen.generate_exam_or_practice_set(
            store, subject='TOAN', grade='Lớp 12', topic='vecto_khong_gian_oxyz', settings=cfg
        )
        assert math_cur['pacingState'] == qgen.PACING_CURRENT_STUDYING
        assert math_cur['targetScoreBand'] == '7.0-8.5'
        assert [q['questionFormat'] for q in math_cur['questions']] == [
            'MULTIPLE_CHOICE',
            'TRUE_FALSE',
            'SHORT_ANSWER',
        ]
        ok_sa, norm_sa = qgen.validate_qd764_short_answer(
            math_cur['questions'][2]['shortAnswer']['canonical']
        )
        assert ok_sa and len(norm_sa) <= 4

        math_old = qgen.generate_exam_or_practice_set(
            store, subject='TOAN', grade='Lớp 12', topic='khao_sat_ham_so', settings=cfg
        )
        assert math_old['pacingState'] == qgen.PACING_REVIEW_STUDIED
        assert math_old['targetScoreBand'] == '8.5-9.5+'

        # 2. KHTN & Địa lí (Lý, Hóa, Sinh, Địa) -> đủ 3 phần theo QĐ 764/QĐ-BGDĐT + SHORT_ANSWER <= 4 ký tự
        for sci_subj in ('VAT_LY', 'HOA_HOC', 'SINH_HOC', 'DIA_LY'):
            sci_bundle = qgen.generate_exam_or_practice_set(
                store, subject=sci_subj, grade='Lớp 12', settings=cfg
            )
            assert [q['questionFormat'] for q in sci_bundle['questions']] == [
                'MULTIPLE_CHOICE',
                'TRUE_FALSE',
                'SHORT_ANSWER',
            ]
            sa_val = sci_bundle['questions'][2]['shortAnswer']['canonical']
            assert len(sa_val) <= 4
            assert sci_bundle['questions'][2]['shortAnswer']['roundingRuleVi']

        # 3. KHXH & Tin/Công nghệ (Lịch sử, GDKT&PL, Tin học, Công nghệ CN/NN) -> CHỈ 2 phần (MCQ + TRUE_FALSE), 0 SHORT_ANSWER
        for soc_subj in ('LICH_SU', 'GDKT_PL', 'TIN_HOC', 'CONG_NGHE_CN', 'CONG_NGHE_NN'):
            soc_bundle = qgen.generate_exam_or_practice_set(
                store, subject=soc_subj, grade='Lớp 12', settings=cfg
            )
            formats = [q['questionFormat'] for q in soc_bundle['questions']]
            assert formats == ['MULTIPLE_CHOICE', 'TRUE_FALSE']
            assert 'SHORT_ANSWER' not in formats
            if soc_subj in ('LICH_SU', 'GDKT_PL'):
                assert len(soc_bundle['questions'][1]['contextPassageVi']) >= 40

        # 4. Tiếng Anh -> CHỈ MULTIPLE_CHOICE chuẩn mới (Leaflet Cloze + Arrangement)
        eng_bundle = qgen.generate_exam_or_practice_set(
            store, subject='TIENG_ANH', grade='Lớp 12', settings=cfg
        )
        assert all(q['questionFormat'] == 'MULTIPLE_CHOICE' for q in eng_bundle['questions'])
        assert all(len(q['contextPassageVi']) >= 40 for q in eng_bundle['questions'])
    finally:
        session.close()


def test_t136_quality_feedback_loop_archives_easy_and_grade_review_api(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    app = create_app(cfg)
    headers = {'Authorization': 'Bearer dev:t136_student_12a1'}

    with TestClient(app) as client:
        client.patch(
            '/v1/me',
            headers=headers,
            json={
                'alias': 'Minh 12A1',
                'gradeLevel': 'Lớp 12',
                'selectedSubjects': ['TOAN', 'VAT_LY', 'LICH_SU', 'TIENG_ANH'],
            },
        )

        gen_resp = client.post(
            '/v1/exams/generate',
            headers=headers,
            json={
                'subjectCode': 'TOAN',
                'gradeLevel': 'Lớp 12',
                'topicId': 'vecto_khong_gian_oxyz',
                'includeSolutionForPractice': False,
            },
        )
        assert gen_resp.status_code == 200, gen_resp.text
        questions = gen_resp.json()['questions']
        assert len(questions) == 3
        assert 'correctIndex' not in questions[0]

        q1_id = questions[0]['questionId']
        q2_id = questions[1]['questionId']
        q3_id = questions[2]['questionId']

        grade_resp = client.post(
            '/v1/exams/grade-and-review',
            headers=headers,
            json={
                'submissions': [
                    {'questionId': q1_id, 'chosenOptionIndex': 1},
                    {'questionId': q2_id, 'trueFalseChoices': [True, False, True, True]},
                    {'questionId': q3_id, 'shortAnswerText': '8'},
                ]
            },
        )
        assert grade_resp.status_code == 200, grade_resp.text
        body = grade_resp.json()
        assert body['totalQuestions'] == 3
        assert body['totalEarnedPoints'] == 0.5
        reviews = body['reviews']
        assert 'quên trừ 2A' in reviews[0]['whereWentWrongVi']
        assert len(reviews[0]['stepByStepSolutionVi']) >= 3
        assert reviews[1]['earnedPoints'] == 0.5
        assert len(reviews[1]['statementReviews']) == 4
        assert 'tâm tỉ cự' in reviews[2]['whereWentWrongVi']

        store, session = FirestoreBankStore.from_default_engine(cfg)
        try:
            for _ in range(19):
                qfl.record_question_attempt(store, question_id=q1_id, is_correct=True)
            updated = store.get_document('generated_questions', q1_id)
            assert updated is not None
            assert updated['attemptCount'] == 20
            assert updated['correctCount'] == 19
            assert updated['status'] == qfl.STATUS_ARCHIVED_EASY

            preview = qgen.build_generation_prompt_preview(
                store,
                subject='TOAN',
                grade='Lớp 12',
                topic='vecto_khong_gian_oxyz',
            )
            assert preview['negativeExamplesCount'] >= 1
            assert qfl.NEGATIVE_EXAMPLES_DIRECTIVE_VI in preview['negativeExamplesPromptBlock']
        finally:
            session.close()
