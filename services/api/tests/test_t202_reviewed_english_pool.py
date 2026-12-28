import pytest
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session

from app.db.base import Base
from app.db.models import Question
from app.services.vnhsge_english_drafts import parse_english_draft, stage_english_drafts
from app.services.reviewed_english_pool import InsufficientReviewedQuestions, select_reviewed_english_questions


def _draft(i):
    return parse_english_draft({
        'ID': f'synthetic-{i}',
        'Question': f'Question {i}: select the fruit.\nA. apple\nB. chair\nC. door\nD. window',
        'Choice': 'A', 'Explanation': 'An apple is a fruit.',
        'Image_Question': '', 'Image_Answer': '',
    }, source_file='synthetic/english.json', source_revision='synthetic-rev')


def _promote(question):
    question.status = 'published'
    question.source_type = 'approved_bank'
    question.approved_by = 'reviewer-test'
    question.rubric_revision = 1
    question.topic_id = 'english_review'
    question.rubric_json = {**question.rubric_json,
        'rights_status': 'approved', 'review_status': 'approved',
        'editor_id': 'editor-test', 'reviewer_id': 'reviewer-test', 'approved_at': '2026-01-01T00:00:00Z',
        'scoring_policy_version': 'practice-v1', 'curriculum': 'gdpt_2018',
    }


def test_selection_requires_40_reviewed_items_and_excludes_drafts():
    engine = create_engine('sqlite+pysqlite:///:memory:')
    Base.metadata.create_all(engine)
    with Session(engine) as db:
        with db.begin():
            stage_english_drafts(db, [_draft(i) for i in range(41)])
            rows = db.scalars(select(Question).order_by(Question.id)).all()
            for row in rows[:39]: _promote(row)
        with pytest.raises(InsufficientReviewedQuestions) as exc:
            select_reviewed_english_questions(db, grade_band='Lớp 12', count=40)
        assert exc.value.available == 39
        db.rollback()
        with db.begin():
            rows = db.scalars(select(Question).order_by(Question.id)).all()
            _promote(rows[39])
        selected = select_reviewed_english_questions(db, grade_band='Lớp 12', count=40)
        assert len(selected) == 40
        assert len({q.id for q in selected}) == 40
        assert all(q.status == 'published' and q.approved_by == 'reviewer-test' for q in selected)
        with pytest.raises(InsufficientReviewedQuestions) as exc:
            select_reviewed_english_questions(db, grade_band='Lớp 12', count=40,
                                              exclude_ids={selected[0].id})
        assert exc.value.available == 39
    engine.dispose()


def test_missing_rights_review_or_revision_are_never_selected():
    engine = create_engine('sqlite+pysqlite:///:memory:')
    Base.metadata.create_all(engine)
    with Session(engine) as db:
        with db.begin():
            stage_english_drafts(db, [_draft(i) for i in range(4)])
            rows = db.scalars(select(Question).order_by(Question.id)).all()
            for row in rows: _promote(row)
            rows[0].approved_by = None
            rows[1].rubric_revision = 0
            rows[2].rubric_json = {**rows[2].rubric_json, 'rights_status': 'needs_review'}
            rows[3].answer_spec_json = {**rows[3].answer_spec_json, 'options': ['A', 'A', 'C', 'D']}
        with pytest.raises(InsufficientReviewedQuestions) as exc:
            select_reviewed_english_questions(db, grade_band='Lớp 12', count=1)
        assert exc.value.available == 0
    engine.dispose()
