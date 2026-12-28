"""Parse VNHSGE English rows into review-only drafts; no persistence or publication."""
from __future__ import annotations

import hashlib
import json
import re
from typing import Any


class DraftParseError(ValueError):
    """An input row is incomplete or ambiguous and requires manual review."""


_OPTION_MARKER = re.compile(r'(?<!\S)([A-D])[.)]\s+')


def parse_english_draft(row: dict[str, Any], *, source_file: str, source_revision: str) -> dict[str, Any]:
    """Return a non-published draft without inferring source rights or reviewer approval."""
    if not isinstance(row, dict) or not source_file.strip() or not source_revision.strip():
        raise DraftParseError('missing_source_metadata')
    source_id = str(row.get('ID') or '').strip()
    question = str(row.get('Question') or '').strip()
    answer = str(row.get('Choice') or '').strip().upper()
    explanation = str(row.get('Explanation') or '').strip()
    if not source_id or not question or answer not in {'A', 'B', 'C', 'D'}:
        raise DraftParseError('missing_question_or_answer')
    if str(row.get('Image_Question') or '').strip() or str(row.get('Image_Answer') or '').strip():
        raise DraftParseError('image_requires_manual_review')
    markers = list(_OPTION_MARKER.finditer(question))
    if [m.group(1) for m in markers] != ['A', 'B', 'C', 'D']:
        raise DraftParseError('ambiguous_option_markers')
    stem = question[:markers[0].start()].strip()
    options = [question[m.end(): markers[i + 1].start() if i + 1 < len(markers) else len(question)].strip()
               for i, m in enumerate(markers)]
    if not stem or any(not option for option in options):
        raise DraftParseError('missing_stem_or_option')
    normalized = [' '.join(option.split()).casefold() for option in options]
    if len(set(normalized)) != 4:
        raise DraftParseError('duplicate_options')
    identity = {'id': source_id, 'file': source_file.strip(), 'revision': source_revision.strip(),
                'stem': stem, 'options': options, 'answer': answer, 'explanation': explanation}
    digest = hashlib.sha256(json.dumps(identity, ensure_ascii=False, sort_keys=True).encode('utf-8')).hexdigest()
    return {
        'status': 'draft', 'reviewer': None, 'rightsStatus': 'needs_review',
        'source': {'kind': 'vnhsge', 'file': source_file.strip(), 'revision': source_revision.strip(),
                   'itemId': source_id},
        'contentHash': digest, 'subject': 'TIENG_ANH', 'questionFormat': 'MULTIPLE_CHOICE',
        'stem': stem, 'options': options, 'correctIndex': ord(answer) - ord('A'),
        'explanationVi': explanation, 'needsRubricReview': True,
    }


def stage_english_drafts(db: Any, drafts: list[dict[str, Any]]) -> int:
    """Stage drafts in the caller's transaction. Never approve or publish them."""
    from app.db.models import Question
    from app.services.question_generator import validate_displayed_mcq_options

    prepared: list[tuple[str, dict[str, Any]]] = []
    ids: set[str] = set()
    for draft in drafts:
        if not isinstance(draft, dict) or draft.get('status') != 'draft':
            raise DraftParseError('invalid_draft_status')
        if draft.get('reviewer') is not None or draft.get('rightsStatus') != 'needs_review':
            raise DraftParseError('invalid_review_state')
        if draft.get('needsRubricReview') is not True or draft.get('subject') != 'TIENG_ANH':
            raise DraftParseError('invalid_draft_metadata')
        source = draft.get('source')
        options = draft.get('options')
        index = draft.get('correctIndex')
        if not isinstance(source, dict) or source.get('kind') != 'vnhsge':
            raise DraftParseError('missing_source_metadata')
        if not all(isinstance(source.get(key), str) and source[key].strip() for key in ('file', 'revision', 'itemId')):
            raise DraftParseError('missing_source_metadata')
        if not isinstance(options, list) or len(options) != 4 or not all(isinstance(o, str) and o.strip() for o in options):
            raise DraftParseError('missing_stem_or_option')
        if type(index) is not int or not 0 <= index <= 3:
            raise DraftParseError('missing_question_or_answer')
        if not validate_displayed_mcq_options(options)[0]:
            raise DraftParseError('duplicate_options')
        stem, explanation = draft.get('stem'), draft.get('explanationVi')
        if not isinstance(stem, str) or not stem.strip() or not isinstance(explanation, str):
            raise DraftParseError('missing_question_or_answer')
        identity = {'id': source['itemId'], 'file': source['file'], 'revision': source['revision'],
                    'stem': stem, 'options': options, 'answer': 'ABCD'[index], 'explanation': explanation}
        digest = hashlib.sha256(json.dumps(identity, ensure_ascii=False, sort_keys=True).encode('utf-8')).hexdigest()
        if draft.get('contentHash') != digest:
            raise DraftParseError('content_hash_mismatch')
        qid = f'vnhsge-draft-{digest[:32]}'
        if qid in ids:
            raise DraftParseError('duplicate_draft_id')
        ids.add(qid)
        prepared.append((qid, draft))

    # Check all existing IDs before any write, so conflicts cannot partially update a batch.
    existing: dict[str, Question] = {}
    with db.no_autoflush:
        for qid, draft in prepared:
            row = db.get(Question, qid)
            if row is not None:
                if (row.status != 'draft' or row.source_type != 'vnhsge_draft'
                        or (row.rubric_json or {}).get('content_hash') != draft['contentHash']):
                    raise DraftParseError('existing_id_conflict')
                existing[qid] = row

    added = 0
    for qid, draft in prepared:
        if qid in existing:
            continue
        db.add(Question(
            id=qid, subject_code='TIENG_ANH', grade_band='Lớp 12', topic_id='needs_review',
            difficulty=1, prompt=draft['stem'],
            answer_spec_json={'format': 'MULTIPLE_CHOICE', 'options': draft['options'],
                              'correctIndex': draft['correctIndex']},
            rubric_json={'source': draft['source'], 'content_hash': draft['contentHash'],
                         'rights_status': 'needs_review', 'rights_assertion': 'user_attested',
                         'review_status': 'pending', 'explanation_draft': draft['explanationVi']},
            status='draft', source_type='vnhsge_draft', approved_by=None,
            revision=1, rubric_revision=0,
        ))
        added += 1
    db.flush()
    return added
