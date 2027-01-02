"""Tests for T223 `/game-ai` Boss AI Hierarchical FSM & Hysteresis (`services/api`)."""

from __future__ import annotations

import re

from app.services.boss_ai_engine import (
    BossPerception,
    PHASE_COUNTER,
    PHASE_DEFEATED,
    PHASE_OVERDRIVE,
    PHASE_PRESSURE,
    PHASE_PROBE,
    PHASE_STAGGERED,
    SUBJECT_BOSS_ROSTER,
    compute_player_hit_damage,
    evaluate_boss_ai_turn,
    run_fsm_hysteresis_smoke_check,
)

BANNED_RE = re.compile(
    r'\b(?:API|LLM|JSON|RAG|Elo|FSRS|LaTeX|Prompt|Token|Debug|Mock|Fallback|Schema|Fine-tune)\b',
    re.IGNORECASE,
)


def test_boss_ai_fsm_hysteresis_no_flicker() -> None:
    res = run_fsm_hysteresis_smoke_check()
    assert res['flickerFree'] is True
    assert res['transitionsAround75'] <= 1


def test_boss_ai_fsm_all_phases_and_stagger_combo() -> None:
    p_probe = evaluate_boss_ai_turn(
        BossPerception(100, 100, 100, 100, 0, PHASE_PROBE, False, 'Nguyên hàm', 'TOAN', 1)
    )
    assert p_probe.next_phase == PHASE_PROBE
    assert not BANNED_RE.search(p_probe.intent_vi)

    p_pressure = evaluate_boss_ai_turn(
        BossPerception(60, 100, 90, 100, 1, PHASE_PROBE, False, 'Nguyên hàm', 'TOAN', 2)
    )
    assert p_pressure.next_phase == PHASE_PRESSURE

    p_stagger = evaluate_boss_ai_turn(
        BossPerception(60, 100, 90, 100, 3, PHASE_PRESSURE, False, 'Nguyên hàm', 'TOAN', 3)
    )
    assert p_stagger.next_phase == PHASE_STAGGERED
    assert p_stagger.is_staggered is True
    assert p_stagger.damage_multiplier_on_player_hit == 1.5

    p_counter = evaluate_boss_ai_turn(
        BossPerception(35, 100, 80, 100, 1, PHASE_PRESSURE, False, 'Nguyên hàm', 'TOAN', 4)
    )
    assert p_counter.next_phase == PHASE_COUNTER
    assert 'Nguyên hàm' in p_counter.intent_vi

    p_over = evaluate_boss_ai_turn(
        BossPerception(12, 100, 60, 100, 0, PHASE_COUNTER, False, 'Nguyên hàm', 'TOAN', 5)
    )
    assert p_over.next_phase == PHASE_OVERDRIVE

    p_dead = evaluate_boss_ai_turn(
        BossPerception(0, 100, 60, 100, 2, PHASE_OVERDRIVE, False, 'Nguyên hàm', 'TOAN', 6)
    )
    assert p_dead.next_phase == PHASE_DEFEATED


def test_boss_roster_has_all_12_subjects_separated_and_damage_scaling() -> None:
    assert len(SUBJECT_BOSS_ROSTER) == 12
    assert 'CONG_NGHE_CN' in SUBJECT_BOSS_ROSTER
    assert 'CONG_NGHE_NN' in SUBJECT_BOSS_ROSTER
    assert SUBJECT_BOSS_ROSTER['CONG_NGHE_CN']['bossId'] != SUBJECT_BOSS_ROSTER['CONG_NGHE_NN']['bossId']

    d_norm = compute_player_hit_damage(is_correct=True, combo_after=1, staggered=False, boost_active=False)
    d_combo = compute_player_hit_damage(is_correct=True, combo_after=3, staggered=True, boost_active=True)
    assert d_combo > d_norm * 2
    assert compute_player_hit_damage(is_correct=False, combo_after=0, staggered=False, boost_active=False) == 0
