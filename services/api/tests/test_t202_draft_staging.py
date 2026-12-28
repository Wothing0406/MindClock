import copy

import pytest
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session

from app.db.base import Base
from app.db.models import Question
from app.services.vnhsge_english_drafts import DraftParseError, parse_english_draft, stage_english_drafts


def _draft(item_id='draft-01'):
    return parse_english_draft({
        'ID': item_id, 'Question': 'Choose a fruit.\nA. apple\nB. chair\nC. door\nD. window',
        'Choice': 'A', 'Explanation': 'Apple is a fruit.', 'Image_Question': '', 'Image_Answer': '',
    }, source_file='synthetic/sample.json', source_revision='test-revision')


def test_staging_is_transactional_idempotent_and_never_publishes():
    engine = create_engine('sqlite+pysqlite:///:memory:')
    Base.metadata.create_all(engine)
    with Session(engine) as db:
        with db.begin():
            assert stage_english_drafts(db, [_draft()]) == 1
        question = db.scalar(select(Question))
        assert question is not None
        assert question.status == 'draft' and question.source_type == 'vnhsge_draft'
        assert question.approved_by is None and question.rubric_revision == 0
        assert question.rubric_json['rights_status'] == 'needs_review'
        assert question.rubric_json['rights_assertion'] == 'user_attested'
        assert db.scalar(select(Question).where(Question.status == 'published')) is None
        db.rollback()
        with db.begin():
            assert stage_english_drafts(db, [_draft()]) == 0
        assert len(db.scalars(select(Question)).all()) == 1
    engine.dispose()


def test_tampering_and_duplicates_reject_before_any_staging():
    engine = create_engine('sqlite+pysqlite:///:memory:')
    Base.metadata.create_all(engine)
    with Session(engine) as db:
        valid = _draft()
        tampered = copy.deepcopy(_draft('other'))
        tampered['correctIndex'] = 2
        with pytest.raises(DraftParseError):
            stage_english_drafts(db, [valid, tampered])
        assert db.scalars(select(Question)).all() == []
        with pytest.raises(DraftParseError):
            stage_english_drafts(db, [valid, valid])
        assert db.scalars(select(Question)).all() == []
    engine.dispose()


def test_collision_with_existing_published_question_is_not_overwritten():
    engine = create_engine('sqlite+pysqlite:///:memory:')
    Base.metadata.create_all(engine)
    draft = _draft()
    with Session(engine) as db:
        with db.begin():
            db.add(Question(id='vnhsge-draft-' + draft['contentHash'][:32], subject_code='TOAN',
                            grade_band='Lớp 12', topic_id='existing', prompt='Existing question',
                            status='published', source_type='approved_bank', approved_by='reviewer'))
        with pytest.raises(DraftParseError):
            stage_english_drafts(db, [draft])
        found = db.scalar(select(Question))
        assert found.status == 'published' and found.prompt == 'Existing question'
    engine.dispose()


def test_alarm_session_rejects_explicit_vnhsge_draft(tmp_path):
    from fastapi.testclient import TestClient
    from pydantic import SecretStr
    from app.config import Settings
    from app.db.base import build_engine
    from app.db.models import AlarmSession, XpLedger
    from app.main import create_app

    cfg = Settings(_env_file=None, app_env='test',
                   database_url=f'sqlite+pysqlite:///{tmp_path / "t202-draft.db"}',
                   gemini_mock_mode=True, gemini_api_key=SecretStr(''))
    engine = build_engine(cfg)
    Base.metadata.create_all(engine)
    draft = _draft()
    draft_id = 'vnhsge-draft-' + draft['contentHash'][:32]
    with Session(engine) as db, db.begin():
        stage_english_drafts(db, [draft])
    with TestClient(create_app(cfg)) as client:
        res = client.post('/v1/sessions', headers={'Authorization': 'Bearer dev:t202_user'}, json={
            'localSessionId': 'draft_block_test', 'alarmId': 'test',
            'localDate': '2026-12-26', 'questionId': draft_id,
        })
        assert res.status_code == 422
        assert 'QUESTION_NOT_APPROVED' in res.text
    with Session(engine) as db:
        assert db.scalar(select(AlarmSession).where(AlarmSession.local_session_id == 'draft_block_test')) is None
        assert db.scalars(select(XpLedger)).all() == []
    engine.dispose()
