"""Regression checks for negative signs and ambiguous MCQ options."""
from app.services.question_generator import (
    sanitize_student_ui_text,
    validate_displayed_mcq_options,
    validate_qd764_question_payload,
)


def test_sanitizer_preserves_negative_signs_and_arithmetic():
    assert sanitize_student_ui_text('-2.71 V') == '-2.71 V'
    assert sanitize_student_ui_text('(-2,71 V)') == '(-2,71 V)'
    assert sanitize_student_ui_text('0,34 - (-2,37) = 2,71 V') == '0,34 - (-2,37) = 2,71 V'
    assert sanitize_student_ui_text('2 - -3') == '2 - -3'


def test_display_options_keep_negative_and_positive_distinct():
    assert validate_displayed_mcq_options(['-2.71 V', '2.71 V', '2.03 V', '1.35 V'])[0]


def test_display_options_reject_equivalent_numeric_and_text_choices():
    for values in (
        ['2.71 V', '2,710 V', '2.03 V', '1.35 V'],
        ['giá trị A', '  GIÁ TRỊ A  ', 'giá trị C', 'giá trị D'],
        ['1', '1,0', '2', '3'],
        ['1', '', '2', '3'],
    ):
        assert not validate_displayed_mcq_options(values)[0]


def test_payload_validation_checks_displayed_options_before_accepting():
    item = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Giá trị đo được là bao nhiêu?',
        'options': ['2.71 V', '2,710 V', '-2.71 V', '1.35 V'],
        'correctIndex': 0,
        'solution': {'stepByStepVi': ['Bước 1: tính.', 'Bước 2: đối chiếu.']},
    }
    assert not validate_qd764_question_payload(item, subject_spec={'subject': 'HOA_HOC', 'allowedFormats': ['MULTIPLE_CHOICE']})[0]

def test_practice_endpoint_rejects_ambiguous_options_and_keeps_valid_sign(tmp_path, monkeypatch):
    from fastapi.testclient import TestClient
    from pydantic import SecretStr
    from app.config import Settings
    from app.db.base import Base, build_engine
    from app.main import create_app
    import app.routes.v1 as route_module

    config = Settings(_env_file=None, app_env='test', database_url=f'sqlite+pysqlite:///{tmp_path / "t199.db"}', gemini_mock_mode=True, gemini_api_key=SecretStr(''))
    engine = build_engine(config)
    Base.metadata.create_all(bind=engine)
    app = create_app(config)
    question = {
        'questionId': 'test_t199', 'subject': 'HOA_HOC', 'grade': '12',
        'questionFormat': 'MULTIPLE_CHOICE', 'stem': 'Chọn giá trị hiệu điện thế đúng.',
        'options': ['2.03 V', '2.71 V', '1.35 V', '2,710 V'], 'correctIndex': 1,
    }
    monkeypatch.setattr(route_module, 'generate_exam_or_practice_set', lambda *args, **kwargs: {'questions': [question]})
    with TestClient(app) as client:
        body = {'subjectCode': 'HOA_HOC', 'questionCount': 1, 'includeSolutionForPractice': True}
        response = client.post('/v1/exams/generate-practice', json=body)
        assert response.status_code == 422
        assert '2.71 V' not in response.text
        question['options'][3] = '-2.71 V'
        response = client.post('/v1/exams/generate-practice', json=body)
        assert response.status_code == 200
        shown = response.json()['questions'][0]
        assert shown['options'] == ['2.03 V', '2.71 V', '1.35 V', '-2.71 V']
        assert shown['correctIndex'] == 1
    engine.dispose()
