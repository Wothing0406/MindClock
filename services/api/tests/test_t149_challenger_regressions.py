"""Permanent Gate 2 regression tests for T149 (authored by teamwork_challenger)."""

from __future__ import annotations

import json
from pathlib import Path

from pydantic import SecretStr

from app.config import Settings
from app.db.base import Base, build_engine, create_session_factory
from app.db.models import User
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.learning_profile_service import (
    record_practice_outcome_signal,
    synthesize_subject_learning_profile,
)
from app.services.vnhsge_corpus_analyzer import (
    _resolve_default_raw_json_root,
    analyze_vnhsge_corpus,
)


def _make_settings(tmp_path: Path, db_name: str) -> Settings:
    return Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{tmp_path / db_name}',
        allow_dev_bearer=True,
        local_dev_bearer_uid_fallback=True,
        gemini_mock_mode=True,
        gemini_api_key=SecretStr(''),
        jwt_secret_key='t149-challenger-regression-key-32bytes!',
    )


def test_t149_regression_default_raw_root_resolves_when_local_corpus_exists(
    tmp_path: Path,
) -> None:
    """When local VNHSGE raw corpus exists in repo, analyze_vnhsge_corpus(raw_dir=None)
    must resolve repo root (not services/api/app) and scan local_raw_corpus without leaks."""
    expected_local_raw = (
        Path(__file__).resolve().parents[3]
        / 'data'
        / 'research'
        / 'raw'
        / 'vnhsge'
        / 'Dataset'
        / 'VNHSGE-V'
        / 'JSON format'
    )
    if not expected_local_raw.is_dir():
        return

    resolved = _resolve_default_raw_json_root()
    assert resolved == expected_local_raw, (
        f'Expected repo raw corpus dir {expected_local_raw}, got {resolved}'
    )

    cfg = _make_settings(tmp_path, 'reg_corpus.db')
    engine = build_engine(cfg)
    Base.metadata.create_all(bind=engine)
    SessionLocal = create_session_factory(engine)
    try:
        with SessionLocal() as db:
            store = FirestoreBankStore(db, settings=cfg)
            prof = analyze_vnhsge_corpus(store, raw_dir=None, force_refresh=True)
            assert prof['sourceMode'] == 'local_raw_corpus'
            assert prof['neverServeVerbatim'] is True
            assert int(prof['scannedExamFiles']) >= 400
            assert int(prof['totalReferenceEntries']) >= 17000
            serialized = json.dumps(prof, ensure_ascii=False)
            for forbidden_key in ('"Question"', '"Choice"', '"Explanation"', '"stem"', '"options"'):
                assert forbidden_key not in serialized
    finally:
        engine.dispose()


def test_t149_regression_low_accuracy_topic_not_marked_strength_or_resolved_error(
    tmp_path: Path,
) -> None:
    """A topic with 3 wrong attempts followed by 1 correct attempt (25% accuracy)
    must remain in errors/weakTopics and MUST NOT appear in strengths or resolvedErrors."""
    cfg = _make_settings(tmp_path, 'reg_profile_conv.db')
    engine = build_engine(cfg)
    Base.metadata.create_all(bind=engine)
    SessionLocal = create_session_factory(engine)
    try:
        with SessionLocal() as db:
            uid = '11111111-2222-3333-4444-555555555555'
            db.add(User(id=uid, auth_subject=f'sub:{uid}', alias='HS', grade_band='Lớp 12'))
            db.commit()

            store = FirestoreBankStore(db, settings=cfg)
            for idx in range(3):
                record_practice_outcome_signal(
                    store,
                    db,
                    user_id=uid,
                    subject_code='TOAN',
                    grade_level='Lớp 12',
                    topic_id='khao_sat_ham_so',
                    topic_title_vi='Khảo sát hàm số',
                    is_correct=False,
                    misconception_vi=f'Nhầm dấu đạo hàm #{idx}',
                    elapsed_ms=8000,
                )
            record_practice_outcome_signal(
                store,
                db,
                user_id=uid,
                subject_code='TOAN',
                grade_level='Lớp 12',
                topic_id='khao_sat_ham_so',
                topic_title_vi='Khảo sát hàm số',
                is_correct=True,
                elapsed_ms=8000,
            )
            db.commit()

            prof = synthesize_subject_learning_profile(
                store,
                db,
                user_id=uid,
                subject_code='TOAN',
                grade_level='Lớp 12',
            )
            assert 'khao_sat_ham_so' in prof['weakTopics']
            assert any(e.get('topicId') == 'khao_sat_ham_so' for e in prof['errors'])
            assert 'khao_sat_ham_so' not in prof['strongTopics']
            assert not any(
                s.get('topicId') == 'khao_sat_ham_so' for s in prof['strengths']
            ), f"25% accuracy topic leaked into strengths: {prof['strengths']}"
            assert not any(
                r.get('topicId') == 'khao_sat_ham_so' for r in prof['resolvedErrors']
            ), f"25% accuracy topic prematurely marked resolved: {prof['resolvedErrors']}"
    finally:
        engine.dispose()
