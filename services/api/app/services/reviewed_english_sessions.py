"""Owner-bound reviewed English practice sessions with server-side grading."""
from __future__ import annotations

from copy import deepcopy
from datetime import datetime, timedelta, timezone
import hashlib
import json
import re
import uuid
from typing import Any

from sqlalchemy import select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.db.models import EvolvingFirestoreDoc, Question
from app.services.reviewed_english_pool import _is_reviewed_vnhsge_mcq, select_reviewed_english_questions

_COLLECTION = 'reviewed_english_sessions'
_REF = re.compile(r'^vne1_([0-9a-f]{32})_(\d{1,2})$')


class ReviewedSessionError(ValueError):
    def __init__(self, code: str, message: str, status: int = 409) -> None:
        super().__init__(message)
        self.code, self.status = code, status


def create_reviewed_english_session(db: Session, *, owner_id: str, grade_band: str,
                                    count: int, timed_exam: bool, topic_id: str | None = None,
                                    exclude_refs: list[str] | None = None,
                                    session_id: str | None = None) -> dict[str, Any]:
    if not owner_id:
        raise ReviewedSessionError('AUTH_REQUIRED', 'Bạn cần đăng nhập để làm đề.', 401)
    request_data = {'grade_band': grade_band, 'count': count, 'timed_exam': bool(timed_exam),
                    'topic_id': topic_id or '', 'exclude_refs': sorted(set(exclude_refs or []))}
    request_hash = hashlib.sha256(json.dumps(request_data, ensure_ascii=False, sort_keys=True).encode('utf-8')).hexdigest()
    if session_id is not None:
        if not re.fullmatch(r'[0-9a-f]{32}', session_id):
            raise ReviewedSessionError('INVALID_SESSION', 'Phiên làm bài không hợp lệ.', 422)
        existing = db.scalar(select(EvolvingFirestoreDoc).where(
            EvolvingFirestoreDoc.collection_name == _COLLECTION, EvolvingFirestoreDoc.doc_id == session_id))
        if existing is not None:
            if (existing.payload_json or {}).get('owner_id') != owner_id:
                raise ReviewedSessionError('SESSION_NOT_FOUND', 'Không tìm thấy phiên làm bài.', 404)
            if (existing.payload_json or {}).get('request_hash') != request_hash:
                raise ReviewedSessionError('SESSION_CONFLICT', 'Bản lưu đã thay đổi; hãy tạo đề mới.', 409)
            return get_reviewed_english_session(db, owner_id=owner_id, session_id=session_id)
    excluded: set[str] = set()
    previous: dict[str, list[tuple[int, str]]] = {}
    for ref in exclude_refs or []:
        match = _REF.fullmatch(ref) if isinstance(ref, str) else None
        if match:
            previous.setdefault(match.group(1), []).append((int(match.group(2)), ref))
    if previous:
        records = db.scalars(select(EvolvingFirestoreDoc).where(
            EvolvingFirestoreDoc.collection_name == _COLLECTION,
            EvolvingFirestoreDoc.doc_id.in_(list(previous))))
        for old in records:
            if (old.payload_json or {}).get('owner_id') != owner_id:
                continue
            items = (old.payload_json or {}).get('items') or []
            for index, ref in previous[old.doc_id]:
                if index < len(items) and items[index].get('ref') == ref:
                    excluded.add(str(items[index].get('id') or ''))
    rows = select_reviewed_english_questions(db, grade_band=grade_band, count=count,
                                             exclude_ids=excluded, topic_id=topic_id)
    session_id = session_id or uuid.uuid4().hex
    items, public = [], []
    for i, row in enumerate(rows):
        reference = f'vne1_{session_id}_{i}'
        items.append({'ref': reference, 'id': row.id, 'revision': row.revision,
                      'rubric_revision': row.rubric_revision, 'content_hash': row.rubric_json['content_hash']})
        public.append({'questionId': reference, 'subject': 'TIENG_ANH', 'grade': grade_band,
                       'topic': row.topic_id, 'topicTitleVi': 'Tiếng Anh', 'examPart': 1,
                       'examPartLabelVi': 'Chọn 1 đáp án', 'questionFormat': 'MULTIPLE_CHOICE',
                       'stem': row.prompt, 'options': list(row.answer_spec_json['options'])})
    now = datetime.now(timezone.utc)
    duration = 50 if count == 40 else max(5, round(count * 50 / 40))
    timer_deadline = (now + timedelta(minutes=duration)).isoformat() if timed_exam else None
    db.add(EvolvingFirestoreDoc(
        id=f'{_COLLECTION}::{session_id}', collection_name=_COLLECTION, doc_id=session_id,
        subject='TIENG_ANH', grade='12', status='ACTIVE', attempt_count=0,
        payload_json={'owner_id': owner_id, 'request_hash': request_hash, 'grade_band': grade_band, 'timed_exam': bool(timed_exam), 'items': items,
                      'answers': {}, 'timer_deadline': timer_deadline, 'expires_at': (now + timedelta(hours=24)).isoformat()},
        created_at=now, updated_at=now,
    ))
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        existing = db.scalar(select(EvolvingFirestoreDoc).where(
            EvolvingFirestoreDoc.collection_name == _COLLECTION, EvolvingFirestoreDoc.doc_id == session_id))
        if existing is None or (existing.payload_json or {}).get('owner_id') != owner_id:
            raise ReviewedSessionError('SESSION_NOT_FOUND', 'Không tìm thấy phiên làm bài.', 404)
        if (existing.payload_json or {}).get('request_hash') != request_hash:
            raise ReviewedSessionError('SESSION_CONFLICT', 'Bản lưu đã thay đổi; hãy tạo đề mới.', 409)
        return get_reviewed_english_session(db, owner_id=owner_id, session_id=session_id)
    return {'sessionId': session_id, 'sessionMode': 'reviewed_english_v1',
            'examDurationMinutes': duration, 'examEndsAt': timer_deadline, 'questions': public}


def get_reviewed_english_session(db: Session, *, owner_id: str, session_id: str) -> dict[str, Any]:
    record = db.scalar(select(EvolvingFirestoreDoc).where(
        EvolvingFirestoreDoc.collection_name == _COLLECTION, EvolvingFirestoreDoc.doc_id == session_id))
    payload = record.payload_json if record is not None else None
    if not isinstance(payload, dict) or not owner_id or payload.get('owner_id') != owner_id:
        raise ReviewedSessionError('SESSION_NOT_FOUND', 'Không tìm thấy phiên làm bài.', 404)
    try:
        expires = datetime.fromisoformat(payload['expires_at'])
    except (ValueError, TypeError, KeyError):
        raise ReviewedSessionError('SESSION_EXPIRED', 'Phiên làm bài không còn hiệu lực.', 410)
    if expires.tzinfo is None or expires <= datetime.now(timezone.utc):
        raise ReviewedSessionError('SESSION_EXPIRED', 'Phiên làm bài không còn hiệu lực.', 410)
    items = payload.get('items') or []
    if not isinstance(items, list) or not items:
        raise ReviewedSessionError('INVALID_SESSION', 'Phiên làm bài không hợp lệ.', 409)
    rows = {q.id: q for q in db.scalars(select(Question).where(Question.id.in_([item['id'] for item in items])))}
    public = []
    grade_band = str(payload.get('grade_band') or 'Lớp 12')
    for meta in items:
        q = rows.get(meta['id'])
        if (q is None or not _is_reviewed_vnhsge_mcq(q) or q.revision != meta['revision']
                or q.rubric_revision != meta['rubric_revision']
                or q.rubric_json.get('content_hash') != meta['content_hash']):
            raise ReviewedSessionError('QUESTION_VERSION_CHANGED', 'Câu hỏi đã thay đổi; hãy tạo đề mới.', 409)
        public.append({'questionId': meta['ref'], 'subject': 'TIENG_ANH', 'grade': grade_band,
                       'topic': q.topic_id, 'topicTitleVi': 'Tiếng Anh', 'examPart': 1,
                       'examPartLabelVi': 'Chọn 1 đáp án', 'questionFormat': 'MULTIPLE_CHOICE',
                       'stem': q.prompt, 'options': list(q.answer_spec_json['options'])})
    result = {'sessionId': session_id, 'sessionMode': 'reviewed_english_v1',
              'examDurationMinutes': 50 if len(items) == 40 else max(5, round(len(items) * 50 / 40)),
              'examEndsAt': payload.get('timer_deadline'), 'questions': public}
    answers = payload.get('answers') or {}
    if answers:
        result['restoredAnswers'] = [
            {'questionId': items[int(index)]['ref'], 'chosenOptionIndex': entry['choice'], 'review': entry['review']}
            for index, entry in answers.items() if index.isdigit() and int(index) < len(items)
        ]
    return result


def grade_reviewed_english_session(db: Session, *, owner_id: str,
                                   submissions: list[dict[str, Any]]) -> dict[str, Any]:
    if not submissions or len(submissions) > 40:
        raise ReviewedSessionError('INVALID_SUBMISSION', 'Bài nộp không hợp lệ.', 422)
    parsed: list[tuple[str, int, int | None]] = []
    session_id = ''
    seen: set[int] = set()
    for entry in submissions:
        if not isinstance(entry, dict):
            raise ReviewedSessionError('INVALID_SUBMISSION', 'Bài nộp không hợp lệ.', 422)
        ref = entry.get('questionId')
        match = _REF.fullmatch(ref) if isinstance(ref, str) else None
        choice = entry.get('chosenOptionIndex')
        if not match or (choice is not None and (type(choice) is not int or not 0 <= choice <= 3)):
            raise ReviewedSessionError('INVALID_SUBMISSION', 'Bài nộp không hợp lệ.', 422)
        if session_id and session_id != match.group(1):
            raise ReviewedSessionError('INVALID_SUBMISSION', 'Bài nộp không hợp lệ.', 422)
        session_id = match.group(1)
        index = int(match.group(2))
        if index in seen:
            raise ReviewedSessionError('INVALID_SUBMISSION', 'Bài nộp có câu bị trùng.', 422)
        seen.add(index)
        parsed.append((ref, index, choice))
    record = db.scalar(select(EvolvingFirestoreDoc).where(
        EvolvingFirestoreDoc.collection_name == _COLLECTION, EvolvingFirestoreDoc.doc_id == session_id))
    if record is None or not owner_id or (record.payload_json or {}).get('owner_id') != owner_id:
        raise ReviewedSessionError('SESSION_NOT_FOUND', 'Không tìm thấy phiên làm bài.', 404)
    payload = deepcopy(record.payload_json or {})
    try:
        expires = datetime.fromisoformat(payload['expires_at'])
    except (ValueError, TypeError, KeyError):
        raise ReviewedSessionError('SESSION_EXPIRED', 'Phiên làm bài không còn hiệu lực.', 410)
    if expires.tzinfo is None or expires <= datetime.now(timezone.utc):
        raise ReviewedSessionError('SESSION_EXPIRED', 'Phiên làm bài không còn hiệu lực.', 410)
    items = payload.get('items') or []
    if not isinstance(items, list) or any(index >= len(items) or items[index].get('ref') != ref
                                          for ref, index, _ in parsed):
        raise ReviewedSessionError('INVALID_SUBMISSION', 'Câu hỏi không thuộc phiên này.', 422)
    full = len(parsed) == len(items) and len(seen) == len(items)
    if payload.get('timed_exam') and not full:
        raise ReviewedSessionError('FULL_SUBMISSION_REQUIRED', 'Hãy nộp toàn bộ đề cùng lúc.', 422)
    if not payload.get('timed_exam') and not full and len(parsed) != 1:
        raise ReviewedSessionError('INVALID_SUBMISSION', 'Hãy chấm một câu hoặc nộp cả đề.', 422)
    if not full and parsed[0][2] is None:
        raise ReviewedSessionError('ANSWER_REQUIRED', 'Hãy chọn một phương án trước khi chấm.', 422)
    answers = payload.get('answers') or {}
    if not isinstance(answers, dict):
        raise ReviewedSessionError('INVALID_SESSION', 'Phiên làm bài không hợp lệ.', 409)
    for _, index, choice in parsed:
        prev = answers.get(str(index))
        if prev is not None and prev.get('choice') != choice:
            raise ReviewedSessionError('ANSWER_ALREADY_SUBMITTED', 'Câu trả lời đã được ghi nhận.', 409)
    qids = [items[index]['id'] for _, index, _ in parsed]
    query = select(Question).where(Question.id.in_(qids)).order_by(Question.id)
    if db.get_bind().dialect.name == 'postgresql':
        query = query.with_for_update()
    rows = {q.id: q for q in db.scalars(query)}
    reviews = []
    for ref, index, choice in parsed:
        meta = items[index]
        q = rows.get(meta['id'])
        if (q is None or not _is_reviewed_vnhsge_mcq(q) or q.revision != meta['revision']
                or q.rubric_revision != meta['rubric_revision']
                or q.rubric_json.get('content_hash') != meta['content_hash']):
            raise ReviewedSessionError('QUESTION_VERSION_CHANGED', 'Câu hỏi đã thay đổi; hãy tạo đề mới.', 409)
        old = answers.get(str(index))
        if old is not None:
            reviews.append(old['review'])
            continue
        correct_index = q.answer_spec_json['correctIndex']
        correct = choice is not None and choice == correct_index
        options = q.answer_spec_json['options']
        explanation = q.rubric_json['explanation_draft']
        review = {'questionId': ref, 'isCorrect': correct, 'status': 'correct' if correct else 'incorrect',
                  'earnedPoints': 0.25 if correct else 0, 'maxPoints': 0.25,
                  'correctAnswerVi': f'{"ABCD"[correct_index]}. {options[correct_index]}',
                  'explanationVi': explanation, 'stepByStepSolutionVi': [explanation],
                  'whereWentWrongVi': '' if correct else 'Bạn hãy đối chiếu với lời giải.',
                  'stem': q.prompt, 'topicTitleVi': 'Tiếng Anh'}
        answers[str(index)] = {'choice': choice, 'review': review}
        reviews.append(review)
    correct_count = sum(1 for review in reviews if review['isCorrect'])
    result = {'totalQuestions': len(reviews), 'correctCount': correct_count,
              'wrongCount': len(reviews) - correct_count,
              'scaledTenPointScore': round(correct_count * 10 / len(reviews), 2), 'reviews': reviews}
    if any(str(index) not in (record.payload_json.get('answers') or {}) for _, index, _ in parsed):
        payload['answers'] = answers
        current_version = record.attempt_count or 0
        outcome = db.execute(update(EvolvingFirestoreDoc).where(
            EvolvingFirestoreDoc.id == record.id, EvolvingFirestoreDoc.attempt_count == current_version
        ).values(payload_json=payload, attempt_count=current_version + 1,
                 status='COMPLETED' if full else 'ACTIVE', updated_at=datetime.now(timezone.utc)))
        if outcome.rowcount != 1:
            db.rollback()
            raise ReviewedSessionError('SESSION_CONFLICT', 'Phiên vừa cập nhật; hãy thử lại.', 409)
        db.commit()
    return result
