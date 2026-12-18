from __future__ import annotations

from app.services.eduskills_adapter import SUBJECT_PEDAGOGY_RULES_VI, normalize_subject_code


def test_t178_gdkt_pl_maps_to_own_pedagogy_rule() -> None:
    assert normalize_subject_code('GDKT_PL') == 'GDKT_PL'
    assert normalize_subject_code('GDCD') == 'GDKT_PL'
    assert 'GDKT_PL' in SUBJECT_PEDAGOGY_RULES_VI
    assert 'quy phạm pháp luật' in SUBJECT_PEDAGOGY_RULES_VI['GDKT_PL']
    assert SUBJECT_PEDAGOGY_RULES_VI['GDKT_PL'] != SUBJECT_PEDAGOGY_RULES_VI['TOAN']
