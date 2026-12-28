"""Tests for F3 (PII Sanitizer & Dual Consent under Law 91/2025/QH15) and U2 (MCTQ/SRI/If–Then)."""

from __future__ import annotations

from pathlib import Path

from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.config import Settings
from app.main import create_app
from app.services.mctq_circadian_service import (
    build_if_then_sleep_plan,
    compute_mctq_metrics,
    compute_sleep_regularity_index,
)
from app.services.pii_sanitizer import sanitize_text_for_llm


def _settings(tmp_path: Path) -> Settings:
    db_file = tmp_path / 'u2_f3.db'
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


def test_f3_pii_sanitizer_redacts_sensitive_tokens() -> None:
    raw = (
        'Em tên Nguyễn Minh Anh, email minhanh@school.edu.vn, '
        'SĐT 0912345678, CCCD 092208001234, '
        'token Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.abc'
    )
    res = sanitize_text_for_llm(raw, known_names=['Nguyễn Minh Anh'])
    clean = res['sanitizedText']
    assert 'minhanh@school.edu.vn' not in clean
    assert '0912345678' not in clean
    assert '092208001234' not in clean
    assert 'Nguyễn Minh Anh' not in clean
    assert 'eyJhbGciOi' not in clean
    assert res['redactedCount'] >= 5
    assert set(['email', 'phone', 'national_id', 'name', 'secret_token']).issubset(set(res['redactedTypes']))


def test_u2_mctq_sri_and_if_then_calculations() -> None:
    # School days: bed 23:00 + 15m SOL -> onset 23:15, wake 05:45 => TST = 6h30 (390m)
    # Free days: bed 00:00 + 15m SOL -> onset 00:15, wake 08:45 => TST = 8h30 (510m)
    m = compute_mctq_metrics(
        school_bed_time='23:00',
        school_sleep_onset_latency_min=15,
        school_wake_time='05:45',
        free_bed_time='00:00',
        free_sleep_onset_latency_min=15,
        free_wake_time='08:45',
        school_days_per_week=5,
    )
    assert m['tstWorkMinutes'] == 390.0
    assert m['tstFreeMinutes'] == 510.0
    assert m['mswTime'] == '02:30'
    assert m['msfTime'] == '04:30'
    assert m['socialJetlagMinutes'] == 120.0
    assert 'không thay thế tư vấn y khoa' in m['disclaimerVi'].lower()

    # Identical schedule -> SRI = 100.0
    sri_perfect = compute_sleep_regularity_index([
        {'bedTime': '22:30', 'wakeTime': '06:00'},
        {'bedTime': '22:30', 'wakeTime': '06:00'},
        {'bedTime': '22:30', 'wakeTime': '06:00'},
    ])
    assert sri_perfect['sriScore'] == 100.0

    # Shifted schedule -> lower SRI
    sri_shift = compute_sleep_regularity_index([
        {'bedTime': '22:00', 'wakeTime': '05:30'},
        {'bedTime': '01:00', 'wakeTime': '09:00'},
    ])
    assert 0.0 <= sri_shift['sriScore'] < 100.0

    plan = build_if_then_sleep_plan(
        trigger_cue='lướt điện thoại lúc 22:45',
        action_response='đặt máy xa giường và bật nhắc ngủ',
        target_bed_time='23:00',
    )
    assert plan['planStatementVi'].startswith('Nếu lướt điện thoại lúc 22:45')
    assert '22:40' in plan['reminderNoteVi']


def test_u2_f3_api_endpoints_dual_consent_and_wellbeing(tmp_path: Path) -> None:
    app = create_app(_settings(tmp_path))
    with TestClient(app) as client:
        # Student yes, guardian no -> effectiveGranted MUST be False!
        dc_partial = client.post(
            '/v1/me/consent/dual',
            headers=_hdrs('hs_minor'),
            json={
                'scope': 'rct_sleep_study',
                'version': '2026-12',
                'studentGranted': True,
                'guardianGranted': False,
                'guardianRelation': 'parent',
            },
        )
        assert dc_partial.status_code == 200
        assert dc_partial.json()['data']['effectiveGranted'] is False

        # Both yes -> effectiveGranted True
        dc_both = client.post(
            '/v1/me/consent/dual',
            headers=_hdrs('hs_minor'),
            json={
                'scope': 'rct_sleep_study',
                'version': '2026-12',
                'studentGranted': True,
                'guardianGranted': True,
                'guardianRelation': 'parent',
            },
        )
        assert dc_both.status_code == 200
        assert dc_both.json()['data']['effectiveGranted'] is True

        mctq_res = client.post(
            '/v1/wellbeing/mctq',
            headers=_hdrs('hs_minor'),
            json={
                'schoolBedTime': '23:00',
                'schoolSleepOnsetLatencyMin': 15,
                'schoolWakeTime': '05:45',
                'freeBedTime': '00:00',
                'freeSleepOnsetLatencyMin': 15,
                'freeWakeTime': '08:45',
                'schoolDaysPerWeek': 5,
                'recentSleepLogs': [
                    {'bedTime': '23:00', 'wakeTime': '05:45'},
                    {'bedTime': '23:00', 'wakeTime': '05:45'},
                ],
            },
        )
        assert mctq_res.status_code == 200
        assert mctq_res.json()['data']['sri']['sriScore'] == 100.0

        if_then = client.post(
            '/v1/wellbeing/if-then-plan',
            headers=_hdrs('hs_minor'),
            json={
                'triggerCue': 'ngại dậy sớm lúc 5h30',
                'actionResponse': 'ngồi dậy uống nước ấm rồi mở MindClock',
                'targetBedTime': '22:45',
            },
        )
        assert if_then.status_code == 200
        assert 'ngồi dậy uống nước ấm' in if_then.json()['data']['planStatementVi']
