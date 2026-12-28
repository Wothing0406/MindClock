from copy import deepcopy

import pytest
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session

from app.db.base import Base
from app.db.models import Question
from app.services.vnhsge_english_drafts import parse_english_draft, stage_english_drafts
from app.services.reviewed_english_sessions import (
    ReviewedSessionError, create_reviewed_english_session, grade_reviewed_english_session,
)


def _draft(i):
    return parse_english_draft({
        'ID': f'session-test-{i}',
        'Question': f'Question {i}: select the fruit.\nA. apple\nB. chair\nC. door\nD. window',
        'Choice': 'A', 'Explanation': 'Apple is a fruit.',
        'Image_Question': '', 'Image_Answer': '',
    }, source_file='synthetic/session.json', source_revision='synthetic-rev')


@pytest.fixture
def db():
    engine = create_engine('sqlite+pysqlite:///:memory:')
    Base.metadata.create_all(engine)
    with Session(engine) as session:
        with session.begin():
            stage_english_drafts(session, [_draft(i) for i in range(40)])
            rows = session.scalars(select(Question)).all()
            for q in rows:
                q.status, q.source_type, q.approved_by = 'published', 'approved_bank', 'teacher-test'
                q.topic_id, q.rubric_revision = 'english_review', 1
                q.rubric_json = {**q.rubric_json, 'rights_status': 'approved', 'review_status': 'approved',
                    'editor_id': 'editor-test', 'reviewer_id': 'teacher-test',
                    'approved_at': '2026-01-01T00:00:00Z', 'scoring_policy_version': 'practice-v1',
                    'curriculum': 'gdpt_2018'}
        yield session
    engine.dispose()


def test_full_exam_hides_answers_enforces_owner_and_retries_idempotently(db):
    exam = create_reviewed_english_session(db, owner_id='user-a', grade_band='Lớp 12',
                                           count=40, timed_exam=True)
    assert len(exam['questions']) == 40
    assert all('correctIndex' not in q and 'solution' not in q for q in exam['questions'])
    submissions = [{'questionId': q['questionId'], 'chosenOptionIndex': 0} for q in exam['questions']]
    with pytest.raises(ReviewedSessionError) as denied:
        grade_reviewed_english_session(db, owner_id='user-b', submissions=submissions)
    assert denied.value.code == 'SESSION_NOT_FOUND'
    with pytest.raises(ReviewedSessionError) as incomplete:
        grade_reviewed_english_session(db, owner_id='user-a', submissions=submissions[:1])
    assert incomplete.value.code == 'FULL_SUBMISSION_REQUIRED'
    result = grade_reviewed_english_session(db, owner_id='user-a', submissions=submissions)
    assert result['correctCount'] == 40 and result['scaledTenPointScore'] == 10
    assert grade_reviewed_english_session(db, owner_id='user-a', submissions=submissions) == result
    changed = deepcopy(submissions)
    changed[0]['chosenOptionIndex'] = 1
    with pytest.raises(ReviewedSessionError) as conflict:
        grade_reviewed_english_session(db, owner_id='user-a', submissions=changed)
    assert conflict.value.code == 'ANSWER_ALREADY_SUBMITTED'


def test_practice_locks_each_answer_then_summarizes_all(db):
    exam = create_reviewed_english_session(db, owner_id='user-a', grade_band='12',
                                           count=40, timed_exam=False)
    subs = [{'questionId': q['questionId'], 'chosenOptionIndex': 0} for q in exam['questions']]
    result = grade_reviewed_english_session(db, owner_id='user-a', submissions=subs[:1])
    assert result['correctCount'] == 1 and result['reviews'][0]['correctAnswerVi'].startswith('A.')
    assert grade_reviewed_english_session(db, owner_id='user-a', submissions=subs[:1]) == result
    with pytest.raises(ReviewedSessionError) as conflict:
        grade_reviewed_english_session(db, owner_id='user-a', submissions=[{**subs[0], 'chosenOptionIndex': 1}])
    assert conflict.value.code == 'ANSWER_ALREADY_SUBMITTED'
    summary = grade_reviewed_english_session(db, owner_id='user-a', submissions=subs)
    assert summary['totalQuestions'] == 40 and summary['correctCount'] == 40


def test_changed_revision_or_duplicate_submission_fails_closed(db):
    exam = create_reviewed_english_session(db, owner_id='user-a', grade_band='12', count=40, timed_exam=False)
    item = {'questionId': exam['questions'][0]['questionId'], 'chosenOptionIndex': 0}
    with pytest.raises(ReviewedSessionError) as dup:
        grade_reviewed_english_session(db, owner_id='user-a', submissions=[item, item])
    assert dup.value.code == 'INVALID_SUBMISSION'
    first = db.scalars(select(Question).order_by(Question.id)).first()
    first.revision += 1
    db.commit()
    with pytest.raises(ReviewedSessionError) as changed:
        grade_reviewed_english_session(db, owner_id='user-a', submissions=[item])
    assert changed.value.code == 'QUESTION_VERSION_CHANGED'


def test_exclusions_and_topic_constraints_never_silently_repeat(db):
    from app.services.reviewed_english_pool import InsufficientReviewedQuestions
    exam = create_reviewed_english_session(db, owner_id='user-a', grade_band='12', count=40, timed_exam=True)
    with pytest.raises(InsufficientReviewedQuestions) as exc:
        create_reviewed_english_session(db, owner_id='user-a', grade_band='12', count=40, timed_exam=True,
                                        exclude_refs=[exam['questions'][0]['questionId']])
    assert exc.value.available == 39
    with pytest.raises(InsufficientReviewedQuestions) as exc:
        create_reviewed_english_session(db, owner_id='user-a', grade_band='12', count=40, timed_exam=True,
                                        topic_id='not-covered')
    assert exc.value.available == 0


def test_restoring_same_session_is_idempotent_and_owner_bound(db):
    session_id = 'a' * 32
    first = create_reviewed_english_session(db, owner_id='user-a', grade_band='12', count=40,
                                            timed_exam=False, session_id=session_id)
    second = create_reviewed_english_session(db, owner_id='user-a', grade_band='12', count=40,
                                             timed_exam=False, session_id=session_id)
    assert first == second
    with pytest.raises(ReviewedSessionError) as mismatch:
        create_reviewed_english_session(db, owner_id='user-a', grade_band='12', count=40,
                                        timed_exam=True, session_id=session_id)
    assert mismatch.value.code == 'SESSION_CONFLICT'
    with pytest.raises(ReviewedSessionError) as denied:
        create_reviewed_english_session(db, owner_id='user-b', grade_band='12', count=40,
                                        timed_exam=False, session_id=session_id)
    assert denied.value.code == 'SESSION_NOT_FOUND'


def test_resume_restores_only_answers_already_submitted(db):
    session_id = 'b' * 32
    exam = create_reviewed_english_session(db, owner_id='user-a', grade_band='12', count=40,
                                           timed_exam=False, session_id=session_id)
    ref = exam['questions'][0]['questionId']
    grade_reviewed_english_session(db, owner_id='user-a',
                                   submissions=[{'questionId': ref, 'chosenOptionIndex': 0}])
    restored = create_reviewed_english_session(db, owner_id='user-a', grade_band='12', count=40,
                                               timed_exam=False, session_id=session_id)
    assert len(restored['restoredAnswers']) == 1
    assert restored['restoredAnswers'][0]['questionId'] == ref
    assert restored['restoredAnswers'][0]['chosenOptionIndex'] == 0
    assert restored['restoredAnswers'][0]['review']['isCorrect'] is True
    assert all('correctIndex' not in q and 'solution' not in q for q in restored['questions'])


def test_practice_wont_reveal_answer_without_a_selection(db):
    exam = create_reviewed_english_session(db, owner_id='user-a', grade_band='12', count=40, timed_exam=False)
    with pytest.raises(ReviewedSessionError) as missing:
        grade_reviewed_english_session(db, owner_id='user-a', submissions=[{
            'questionId': exam['questions'][0]['questionId'], 'chosenOptionIndex': None,
        }])
    assert missing.value.code == 'ANSWER_REQUIRED'
