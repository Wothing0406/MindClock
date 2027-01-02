from __future__ import annotations

from collections import Counter
import json
import logging
from pathlib import Path
import sys

from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.config import Settings
from app.db.base import Base
from app.main import create_app
from app.services.adaptive_elo import (
    BANNED_STUDENT_JARGON_RE,
    THETA_MAX,
    THETA_MIN,
    get_adaptive_profile,
    khoi_pace_and_drink_vi,
    record_adaptive_attempt,
    shifted_logistic_probability,
    update_shifted_logistic_theta,
)
from app.services.ai_dual_pass_verifier import verify_question_dual_pass
from app.services.boss_arena_service import create_boss_encounter_bundle
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.training_event_logger import log_verified_question_event


def _collect_strings(obj) -> list[str]:
    if isinstance(obj, str):
        return [obj]
    if isinstance(obj, dict):
        out: list[str] = []
        for v in obj.values():
            out.extend(_collect_strings(v))
        return out
    if isinstance(obj, list):
        out = []
        for x in obj:
            out.extend(_collect_strings(x))
        return out
    return []


def test_t222_sympy_neurosymbolic_verifier_integration() -> None:
    # 1. Valid algebraic identity passes with symbolicChecked=True
    ok_item = {
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Tính giá trị của (2 + 3)^2.',
        'shortAnswer': {'canonical': '25', 'roundingRuleVi': 'Điền số nguyên.'},
        'verifyEquation': {'lhs': '(2 + 3)**2', 'rhs': '25', 'expectedNumeric': 25},
        'solution': {'stepByStepVi': ['Bước 1: 5^2 = 25.']},
    }
    v_ok = verify_question_dual_pass(ok_item, subject_code='TOAN', strict_image_honesty=False)
    assert v_ok.passed is True
    assert v_ok.symbolic_checked is True

    # 2. Wrong algebraic claim rejected with SYMPY_EQUIVALENCE_FAILED + Vietnamese fix_instructions
    bad_item = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Khai triển hằng đẳng thức (x + 2)^2.',
        'options': ['x^2 + 4', 'x^2 + 4x + 4', 'x^2 + 2x + 4', '2x + 4'],
        'correctIndex': 0,
        'verifyEquation': {'lhs': '(x + 2)**2', 'rhs': 'x**2 + 4'},
        'solution': {'stepByStepVi': ['Bước 1: Khai triển.']},
    }
    v_bad = verify_question_dual_pass(bad_item, subject_code='TOAN', strict_image_honesty=False)
    assert v_bad.passed is False
    assert v_bad.symbolic_checked is True
    assert 'SYMPY_EQUIVALENCE_FAILED' in v_bad.error_codes
    assert 'không tương đương' in v_bad.fix_instructions.lower() or 'sai lệch' in v_bad.fix_instructions.lower()

    # 3. verifyExpressions list checked on VAT_LY / HOA_HOC
    bad_exprs = {
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Tính công suất tiêu thụ với R = 10 Ω, I = 2 A.',
        'shortAnswer': {'canonical': '40', 'roundingRuleVi': 'Điền số nguyên (W).'},
        'verifyExpressions': [{'lhs': '10 * 2**2', 'rhs': '20'}],
        'solution': {'stepByStepVi': ['Bước 1: P = RI^2 = 40 W.']},
    }
    v_exp = verify_question_dual_pass(bad_exprs, subject_code='VAT_LY', strict_image_honesty=False)
    assert v_exp.passed is False
    assert 'SYMPY_EQUIVALENCE_FAILED' in v_exp.error_codes

    # 4. expectedNumeric mismatch with shortAnswer.canonical rejected
    mismatch_num = {
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Tính n = 18 / 18.',
        'shortAnswer': {'canonical': '2', 'roundingRuleVi': 'Điền số nguyên (mol).'},
        'verifyEquation': {'lhs': '18 / 18', 'rhs': '1', 'expectedNumeric': 1},
        'solution': {'stepByStepVi': ['Bước 1: n = 1 mol.']},
    }
    v_num = verify_question_dual_pass(mismatch_num, subject_code='HOA_HOC', strict_image_honesty=False)
    assert v_num.passed is False
    assert 'SYMPY_EQUIVALENCE_FAILED' in v_num.error_codes

    # 5. Unsafe AST payload rejected cleanly (never eval)
    unsafe = {
        'questionFormat': 'MULTIPLE_CHOICE',
        'stem': 'Biểu thức kiểm tra.',
        'options': ['1', '2', '3', '4'],
        'correctIndex': 0,
        'verifyEquation': {'lhs': "__import__('os').system('whoami')", 'rhs': '1'},
        'solution': {'stepByStepVi': ['Bước 1: Kiểm tra.']},
    }
    v_unsafe = verify_question_dual_pass(unsafe, subject_code='TOAN', strict_image_honesty=False)
    assert v_unsafe.passed is False
    assert 'SYMPY_EQUIVALENCE_FAILED' in v_unsafe.error_codes


def test_t222_shifted_logistic_elo_math_and_clamping() -> None:
    # Exact formula checks at D == theta
    assert abs(shifted_logistic_probability(1000, 1000, 0.25) - 0.625) < 1e-6  # MCQ_4
    assert abs(shifted_logistic_probability(1000, 1000, 0.50) - 0.750) < 1e-6  # TRUE_FALSE
    assert abs(shifted_logistic_probability(1000, 1000, 0.00) - 0.500) < 1e-6  # SHORT_ANSWER

    # Bounds clamped strictly within [600, 2200]
    hi_t, _, _ = update_shifted_logistic_theta(
        theta=2195, difficulty_rating=2200, question_format='SHORT_ANSWER', is_correct=True, response_ms=5000
    )
    lo_t, _, _ = update_shifted_logistic_theta(
        theta=605, difficulty_rating=600, question_format='SHORT_ANSWER', is_correct=False, response_ms=5000
    )
    assert THETA_MIN <= lo_t <= hi_t <= THETA_MAX

    # Hint count dampens positive gain
    no_hint_t, _, _ = update_shifted_logistic_theta(
        theta=1000, difficulty_rating=1200, question_format='MCQ_4', is_correct=True, hint_count=0, response_ms=8000
    )
    hinted_t, _, _ = update_shifted_logistic_theta(
        theta=1000, difficulty_rating=1200, question_format='MCQ_4', is_correct=True, hint_count=3, response_ms=8000
    )
    assert no_hint_t > hinted_t > 1000


def test_t222_adaptive_persistence_circadian_and_routes(tmp_path) -> None:
    # Circadian guard: NO coffee after 20:00
    for hour in (20, 21, 22, 23, 0, 1, 2, 3, 4):
        _tip, drink = khoi_pace_and_drink_vi(local_hour=hour)
        low = drink.lower()
        assert 'cà phê' not in low and 'coffee' not in low and 'espresso' not in low

    db_file = tmp_path / 't222_routes.db'
    cfg = Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        gemini_mock_mode=True,
        local_auth_jwt_secret='t222-test-secret-value-long-enough-5678',
    )
    app = create_app(cfg)
    with TestClient(app) as client:
        reg = client.post(
            '/v1/auth/register',
            json={
                'email': 't222_adaptive@example.com',
                'password': 'Password123!',
                'alias': 'Minh T222',
            },
        )
        assert reg.status_code in (200, 201), reg.text
        token = reg.json().get('accessToken') or reg.json().get('idToken') or reg.json().get('token')
        headers = {'Authorization': f'Bearer {token}'}

        # GET /v1/adaptive/profile before any attempt
        prof0 = client.get('/v1/adaptive/profile?subjectCode=TOAN&localHour=21', headers=headers)
        assert prof0.status_code == 200, prof0.text
        p0 = prof0.json()['data']
        assert p0['masteryBandVi'] in {'Cần củng cố', 'Đang lên tay', 'Vững kiến thức', 'Làm chủ'}
        assert p0['challengeTier'] in {1, 2, 3, 4}
        assert 'cà phê' not in p0['suggestedDrinkVi'].lower()

        # POST /v1/adaptive/record-attempt with 3/4 strong Part II sub-items -> cliff boost 0.94
        rec = client.post(
            '/v1/adaptive/record-attempt',
            headers=headers,
            json={
                'subjectCode': 'TOAN',
                'topicCode': 'khao_sat_ham_so',
                'questionFormat': 'TRUE_FALSE',
                'isCorrect': True,
                'difficultyTier': 3,
                'responseMs': 9500,
                'hintCount': 0,
                'localHour': 21,
                'part2SubItems': [
                    {'key': 'a', 'stability': 30.0, 'elapsedDays': 1.0},
                    {'key': 'b', 'stability': 30.0, 'elapsedDays': 1.0},
                    {'key': 'c', 'stability': 30.0, 'elapsedDays': 1.0},
                    {'key': 'd', 'stability': 0.5, 'elapsedDays': 10.0},
                ],
            },
        )
        assert rec.status_code == 200, rec.text
        rd = rec.json()['data']
        assert rd['cliffBoostActive'] is True
        assert abs(rd['desiredRetention'] - 0.94) < 1e-6
        assert rd['linhHintMode'] in {'step_by_step', 'guided_nudge', 'concise_check'}
        assert rd['bossRecommendation']['npcId'] == 'minh'
        assert 'cà phê' not in rd['suggestedDrinkVi'].lower()

        # GET /v1/adaptive/recommendation + zero banned jargon check
        reco = client.get('/v1/adaptive/recommendation?subjectCode=TOAN&localHour=22', headers=headers)
        assert reco.status_code == 200, reco.text
        blob = ' '.join(_collect_strings([p0, rd, reco.json()['data']]))
        assert BANNED_STUDENT_JARGON_RE.search(blob) is None, f'Banned jargon leaked: {blob}'


def test_t222_training_event_logger_strips_pii_and_exports_jsonl(tmp_path) -> None:
    log_path = tmp_path / 'events.jsonl'
    out_dir = tmp_path / 'exported'

    rec_ok = log_verified_question_event(
        {
            'subject': 'TOAN',
            'grade': '12',
            'topic': 'khao_sat_ham_so',
            'questionFormat': 'SHORT_ANSWER',
            'stem': 'Học sinh Nguyễn Văn An (an.nguyen@example.com, 0912345678, CCCD 079205001234) tính (2+3)^2.',
            'shortAnswer': {'canonical': '25'},
            'solution': {'coreMethodVi': 'Tính trong ngoặc trước', 'stepByStepVi': ['Bước 1: 5^2 = 25.']},
        },
        verifier_passed=True,
        symbolic_checked=True,
        user_id='secret_raw_user_id_999',
        known_names=['Nguyễn Văn An'],
        log_path=log_path,
    )
    assert rec_ok['eventType'] == 'verified_question'
    assert 'secret_raw_user_id_999' not in json.dumps(rec_ok, ensure_ascii=False)
    assert 'an.nguyen@example.com' not in rec_ok['questionStem']
    assert '0912345678' not in rec_ok['questionStem']
    assert '079205001234' not in rec_ok['questionStem']
    assert 'Nguyễn Văn An' not in rec_ok['questionStem']

    # Unverified event cannot be stored as verified_question
    rec_bad = log_verified_question_event(
        {
            'subject': 'TOAN',
            'stem': 'Câu sai đáp án dài quá 4 ký tự.',
            'shortAnswer': {'canonical': '123456'},
        },
        verifier_passed=False,
        reject_reasons=['QD764_SHORT_ANSWER_EXCEEDS_4_CHARS'],
        fix_instructions='Rút đáp số về tối đa 4 ký tự.',
        user_id='secret_raw_user_id_999',
        log_path=log_path,
    )
    assert rec_bad['eventType'] == 'rejected_question'

    root_scripts = Path(__file__).resolve().parents[3] / 'scripts'
    if str(root_scripts) not in sys.path:
        sys.path.insert(0, str(root_scripts))
    import export_dataset  # noqa: E402

    events = export_dataset.load_events_jsonl(log_path)
    summary = export_dataset.export_datasets(events, out_dir=out_dir)
    assert summary['sftCount'] == 1
    assert summary['criticCount'] == 1
    assert (out_dir / 'train_sft.jsonl').is_file()
    assert (out_dir / 'train_critic.jsonl').is_file()


def test_t222_qa008_fixed_balanced_cn_and_vat_ly_zero_exhausted(tmp_path) -> None:
    class _CapHandler(logging.Handler):
        def __init__(self) -> None:
            super().__init__(level=logging.WARNING)
            self.msgs: list[str] = []

        def emit(self, record: logging.LogRecord) -> None:
            self.msgs.append(record.getMessage())

    cap = _CapHandler()
    qg_log = logging.getLogger('app.services.question_generator')
    qg_log.addHandler(cap)

    db_file = tmp_path / 't222_qa008.db'
    cfg = Settings(app_env='test', database_url=f'sqlite:///{db_file}', gemini_mock_mode=True)
    eng = create_engine(cfg.database_url, connect_args={'check_same_thread': False})
    Base.metadata.create_all(bind=eng)
    db = sessionmaker(bind=eng)()
    store = FirestoreBankStore(db, settings=cfg)
    try:
        for seed_i in range(3):
            for subj in ('CONG_NGHE_CN', 'VAT_LY'):
                cap.msgs.clear()
                qs = []
                for _ in range(3):
                    b = create_boss_encounter_bundle(
                        store,
                        subject_code=subj,
                        grade_level='Lớp 12',
                        user_id=f'qa008_{subj}_{seed_i}',
                        question_count=10,
                        prefer_live_gemini=False,
                        settings=cfg,
                    )
                    qs.extend(b['questions'])
                stems = Counter(q['stem'].strip() for q in qs)
                topics = Counter(q['topic'] for q in qs)
                exhausted = [m for m in cap.msgs if 'archetype_exhausted' in m]
                assert len(stems) == 30, f'{subj} seed={seed_i}: unique={len(stems)}/30'
                assert topics.most_common(1)[0][1] <= 15, f'{subj} seed={seed_i}: {topics}'
                assert exhausted == [], f'{subj} seed={seed_i}: {exhausted}'
                # Every generated question carries verifierMeta
                for q in qs:
                    vm = q.get('verifierMeta')
                    assert isinstance(vm, dict)
                    assert vm['verifierPassed'] is True
                    assert 'symbolicChecked' in vm
                    assert 'source' in vm
    finally:
        qg_log.removeHandler(cap)
        db.close()
        eng.dispose()
