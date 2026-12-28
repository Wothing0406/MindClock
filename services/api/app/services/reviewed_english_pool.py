"""Internal selection of approved English questions; never exposes answer material."""
from __future__ import annotations

from datetime import datetime
import hashlib
import json
from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.db.models import Question
from app.services.question_generator import validate_displayed_mcq_options


class InsufficientReviewedQuestions(ValueError):
    def __init__(self, *, requested: int, available: int) -> None:
        super().__init__('Chưa đủ câu Tiếng Anh đã duyệt cho số lượng yêu cầu.')
        self.requested = requested
        self.available = available


def _is_reviewed_vnhsge_mcq(row: Question) -> bool:
    """Fail closed on absent review, rights, rubric or source version metadata."""
    if row.status != 'published' or row.source_type != 'approved_bank' or row.target_user_id:
        return False
    if not row.topic_id or row.topic_id == 'needs_review':
        return False
    if not isinstance(row.approved_by, str) or not row.approved_by.strip():
        return False
    if (row.revision or 0) < 1 or (row.rubric_revision or 0) < 1:
        return False
    rubric, spec = row.rubric_json, row.answer_spec_json
    if not isinstance(rubric, dict) or not isinstance(spec, dict):
        return False
    if rubric.get('rights_status') != 'approved' or rubric.get('review_status') != 'approved':
        return False
    if rubric.get('reviewer_id') != row.approved_by or rubric.get('curriculum') != 'gdpt_2018':
        return False
    if not all(isinstance(rubric.get(k), str) and rubric[k].strip() for k in
               ('editor_id', 'reviewer_id', 'approved_at', 'scoring_policy_version')):
        return False
    try:
        approved_at = datetime.fromisoformat(rubric['approved_at'].replace('Z', '+00:00'))
        if approved_at.tzinfo is None:
            return False
    except ValueError:
        return False
    source = rubric.get('source')
    if not isinstance(source, dict) or source.get('kind') != 'vnhsge':
        return False
    if not all(isinstance(source.get(k), str) and source[k].strip() for k in ('itemId', 'file', 'revision')):
        return False
    options, idx, stem = spec.get('options'), spec.get('correctIndex'), row.prompt
    explanation = rubric.get('explanation_draft')
    if spec.get('format') != 'MULTIPLE_CHOICE' or not isinstance(options, list) or len(options) != 4:
        return False
    if type(idx) is not int or not 0 <= idx <= 3 or not isinstance(stem, str) or not stem.strip():
        return False
    if not all(isinstance(o, str) and o.strip() for o in options) or not isinstance(explanation, str) or not explanation.strip():
        return False
    if not validate_displayed_mcq_options(options)[0]:
        return False
    identity: dict[str, Any] = {'id': source['itemId'], 'file': source['file'], 'revision': source['revision'],
                                'stem': stem, 'options': options, 'answer': 'ABCD'[idx], 'explanation': explanation}
    content_hash = hashlib.sha256(json.dumps(identity, ensure_ascii=False, sort_keys=True).encode('utf-8')).hexdigest()
    return rubric.get('content_hash') == content_hash


def select_reviewed_english_questions(
    db: Session, *, grade_band: str, count: int, exclude_ids: set[str] | None = None,
    topic_id: str | None = None,
) -> list[Question]:
    """Return exactly count verified server-only records, or fail without padding."""
    if grade_band.strip() not in {'12', 'Lớp 12'}:
        raise ValueError('Bộ câu hỏi này chỉ hỗ trợ lớp 12.')
    if not 1 <= count <= 40:
        raise ValueError('Số câu phải từ 1 đến 40.')
    exclude = exclude_ids or set()
    rows = db.scalars(
        select(Question).where(Question.subject_code == 'TIENG_ANH',
                               Question.grade_band.in_(['12', 'Lớp 12']),
                               Question.status == 'published', Question.source_type == 'approved_bank')
        .order_by(Question.id)
    )
    eligible: list[Question] = []
    seen: set[tuple[str, str]] = set()
    for row in rows:
        if row.id in exclude or (topic_id and row.topic_id != topic_id) or not _is_reviewed_vnhsge_mcq(row):
            continue
        source = row.rubric_json['source']
        identity = (source['file'], source['itemId'])
        if identity in seen:
            continue
        seen.add(identity)
        eligible.append(row)
    if len(eligible) < count:
        raise InsufficientReviewedQuestions(requested=count, available=len(eligible))
    return eligible[:count]
