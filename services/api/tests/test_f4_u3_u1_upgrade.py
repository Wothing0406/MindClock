"""Tests for F4 (Gemini 2027 config), U3 (Neuro-Symbolic SymPy Verifier) & U1 (FSRS-6 QĐ 764 Sub-Item Optimizer)."""

from __future__ import annotations

import math
from pathlib import Path

from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.config import Settings
from app.main import create_app
from app.services.fsrs6_scheduler import (
    CLIFF_DESIRED_RETENTION,
    DEFAULT_DESIRED_RETENTION,
    FSRS6_DEFAULT_WEIGHTS,
    QD764_RANDOM_EV_4_ITEMS,
    next_interval_days,
    optimize_qd764_part2_subitems,
    retrievability,
    review_fsrs6_card,
)
from app.services.sympy_verifier import verify_equation_equivalence


def _settings(tmp_path: Path) -> Settings:
    db_file = tmp_path / 'f4_u3_u1.db'
    return Settings(
        _env_file=None,
        app_env='test',
        local_dev_bearer_uid_fallback=True,
        gemini_mock_mode=True,
        database_url=f'sqlite:///{db_file.as_posix()}',
        gemini_api_key=SecretStr(''),
    )


def _hdrs(uid: str) -> dict[str, str]:
    return {'Authorization': f'Bearer dev:{uid}'}


def test_f4_gemini_config_defaults_ready_for_2027() -> None:
    cfg = Settings()
    assert cfg.gemini_tts_model != 'gemini-2.5-flash-preview-tts'
    assert cfg.gemini_tts_model == 'gemini-3.8-flash-tts'
    assert cfg.gemini_fast_model == 'gemini-3.5-flash-lite'
    assert cfg.gemini_batch_model == 'gemini-3.5-flash-lite'
    assert cfg.gemini_max_thinking_tokens <= 512
    assert cfg.gemini_strip_pii_before_llm is True


def test_u3_sympy_verifier_exact_wrong_and_ast_security() -> None:
    # 1. Exact algebraic equivalence
    ok = verify_equation_equivalence('(x + 1)^2 - (x - 1)^2', '4*x', num_samples=20)
    assert ok['verified'] is True
    assert ok['status'] == 'verified'
    assert ok['symbolicZero'] is True
    assert ok['sampleChecksTotal'] == 20
    assert ok['sampleChecksPassed'] == 20

    # 2. Trigonometric identity (LHS - RHS = 0)
    trig = verify_equation_equivalence('sin(x)^2 + cos(x)^2', '1', num_samples=20)
    assert trig['verified'] is True
    assert trig['status'] == 'verified'

    # 3. Wrong equation rejected deterministically
    bad = verify_equation_equivalence('(x + 2)^2', 'x^2 + 4', num_samples=20)
    assert bad['verified'] is False
    assert bad['status'] == 'rejected'
    assert 'sai lệch' in bad['reasonVi'].lower()

    # 4. Malicious / unsafe AST injections MUST be rejected without executing
    for evil in [
        "__import__('os').system('echo pwn')",
        "().__class__.__base__.__subclasses__()",
        "open('secret.txt').read()",
        "9**(9**9)",
        "lambda x: x",
    ]:
        res = verify_equation_equivalence(evil, '0')
        assert res['verified'] is False
        assert res['status'] == 'rejected'
        assert res['method'] == 'ast_guard'


def test_u1_fsrs6_curve_and_qd764_part2_cliff_optimizer() -> None:
    # Power-law invariant: R(t=S, S) == 0.90 exactly in FSRS-6
    r_at_s = retrievability(10.0, 10.0)
    assert math.isclose(r_at_s, 0.90, rel_tol=1e-6)
    assert next_interval_days(10.0, 0.90) == 10
    assert next_interval_days(10.0, 0.94) < next_interval_days(10.0, 0.90)
    assert len(FSRS6_DEFAULT_WEIGHTS) == 21

    # Random 4-statement guess baseline exact check
    assert math.isclose(QD764_RANDOM_EV_4_ITEMS, 0.30625, abs_tol=1e-9)

    # First review -> Good vs Again
    first_good = review_fsrs6_card(rating=3)
    assert first_good['state']['reps'] == 1
    assert first_good['nextIntervalDays'] >= 1
    assert first_good['usingDefaultWeights'] is True

    after_lapse = review_fsrs6_card(
        rating=1,
        elapsed_days=5.0,
        prev_stability=first_good['state']['stability'],
        prev_difficulty=first_good['state']['difficulty'],
        prev_reps=1,
        prev_lapses=0,
    )
    assert after_lapse['state']['lapses'] == 1
    assert after_lapse['nextIntervalDays'] == 1

    # QĐ 764 Part II cliff: 3 strong items (R >= 0.80), 1 weak item (R < 0.80)
    opt_cliff = optimize_qd764_part2_subitems([
        {'key': 'a', 'stability': 20.0, 'elapsedDays': 2.0},
        {'key': 'b', 'stability': 20.0, 'elapsedDays': 2.0},
        {'key': 'c', 'stability': 20.0, 'elapsedDays': 2.0},
        {'key': 'd', 'stability': 2.0, 'elapsedDays': 10.0},
    ])
    assert opt_cliff['cliffBoostActive'] is True
    assert opt_cliff['fourthItemCertaintyEvGain'] == 0.25
    assert opt_cliff['subItems'][0]['key'] == 'd'
    assert opt_cliff['subItems'][0]['desiredRetention'] == CLIFF_DESIRED_RETENTION
    assert opt_cliff['subItems'][0]['cliffBoost'] is True
    # Only the weak item gets raised; strong items stay at 0.90 to avoid review bloat
    for other in opt_cliff['subItems'][1:]:
        assert other['desiredRetention'] == DEFAULT_DESIRED_RETENTION
        assert other['cliffBoost'] is False


def test_f4_u3_u1_api_endpoints(tmp_path: Path) -> None:
    app = create_app(_settings(tmp_path))
    with TestClient(app) as client:
        mv = client.post(
            '/v1/math/verify',
            headers=_hdrs('student_u3'),
            json={'lhs': 'x^2 - 9', 'rhs': '(x - 3)*(x + 3)'},
        )
        assert mv.status_code == 200
        assert mv.json()['data']['verified'] is True

        rv = client.post(
            '/v1/fsrs6/review',
            headers=_hdrs('student_u1'),
            json={'rating': 3},
        )
        assert rv.status_code == 200
        assert rv.json()['data']['nextIntervalDays'] >= 1

        op = client.post(
            '/v1/fsrs6/part2-optimize',
            headers=_hdrs('student_u1'),
            json={
                'subItems': [
                    {'key': 'a', 'stability': 15.0, 'elapsedDays': 1.0},
                    {'key': 'b', 'stability': 15.0, 'elapsedDays': 1.0},
                    {'key': 'c', 'stability': 15.0, 'elapsedDays': 1.0},
                    {'key': 'd', 'stability': 1.5, 'elapsedDays': 8.0},
                ]
            },
        )
        assert op.status_code == 200
        assert op.json()['data']['cliffBoostActive'] is True
