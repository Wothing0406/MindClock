"""Ghi nhận sự kiện học tập & kiểm định đã ẩn danh (PII-stripped) ra JSONL (`T222`).

Dữ liệu này phục vụ Tầng B huấn luyện ngoại tuyến (SFT / Critic LoRA hoặc cập nhật Modelfile):
- Tái sử dụng `pii_sanitizer.sanitize_text_for_llm` để loại bỏ email, số điện thoại VN, CCCD/CMND,
  khóa bí mật / token và tên cá nhân.
- Băm một chiều `user_id` sang `anonUserHash` (SHA-256 rút gọn) — không lưu ID thô, ảnh bài làm hay token.
- Không bao giờ gắn nhãn `verified_question` nếu `verifierPassed` là False.
"""

from __future__ import annotations

from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
from typing import Any
import uuid

from app.services.pii_sanitizer import sanitize_text_for_llm

DEFAULT_EVENTS_LOG_PATH = Path(__file__).resolve().parents[2] / 'data' / 'training_events' / 'events.jsonl'


def anonymize_user_id(user_id: str | None) -> str:
    clean = str(user_id or '').strip()
    if not clean:
        return 'anon_unknown'
    salt = os.environ.get('MINDCLOCK_ANON_SALT', 'mindclock-training-v1')
    digest = hashlib.sha256(f'{salt}:{clean}'.encode('utf-8')).hexdigest()
    return f'u_{digest[:16]}'


def _scrub_text(val: Any, known_names: list[str] | tuple[str, ...] | None = None) -> str:
    raw = str(val or '').strip()
    if not raw:
        return ''
    return str(sanitize_text_for_llm(raw, known_names=known_names)['sanitizedText'])


def _scrub_solution(sol: Any, known_names: list[str] | tuple[str, ...] | None = None) -> dict[str, Any]:
    if not isinstance(sol, dict):
        return {}
    steps_raw = sol.get('stepByStepVi')
    steps = (
        [_scrub_text(s, known_names=known_names) for s in steps_raw if str(s or '').strip()]
        if isinstance(steps_raw, list)
        else []
    )
    return {
        'coreMethodVi': _scrub_text(sol.get('coreMethodVi'), known_names=known_names),
        'stepByStepVi': steps,
        'keyFormulaVi': _scrub_text(sol.get('keyFormulaVi'), known_names=known_names),
        'commonMistakeVi': _scrub_text(sol.get('commonMistakeVi'), known_names=known_names),
    }


def _difficulty_bucket(raw: Any) -> str:
    if isinstance(raw, int):
        return {1: 'NB', 2: 'TH', 3: 'VD', 4: 'VDC'}.get(raw, 'TH')
    s = str(raw or 'TH').strip().upper()
    if s in {'NB', 'TH', 'VD', 'VDC'}:
        return s
    return 'TH'


def build_anonymized_training_event(
    *,
    event_type: str,
    subject: str,
    grade: str = '12',
    topic: str = 'tong_hop',
    question_format: str = 'MULTIPLE_CHOICE',
    difficulty_bucket: Any = 'TH',
    question_stem: str = '',
    options: list[str] | None = None,
    correct_index: int | None = None,
    short_answer_canonical: str = '',
    verified_solution: dict[str, Any] | None = None,
    error_pattern: str = '',
    outcome: str = '',
    response_ms: int | None = None,
    hint_count: int = 0,
    verifier_passed: bool = False,
    symbolic_checked: bool = False,
    reject_reasons: list[str] | None = None,
    fix_instructions: str = '',
    source: str = 'verified_bank',
    user_id: str | None = None,
    known_names: list[str] | tuple[str, ...] | None = None,
) -> dict[str, Any]:
    clean_type = str(event_type or 'verified_question').strip().lower()
    if clean_type not in {'verified_question', 'rejected_question', 'attempt_outcome'}:
        clean_type = 'attempt_outcome'
    passed = bool(verifier_passed)
    if clean_type == 'verified_question' and not passed:
        clean_type = 'rejected_question'

    clean_opts = [_scrub_text(o, known_names=known_names) for o in (options or []) if str(o or '').strip()]
    return {
        'eventId': f'tev_{uuid.uuid4().hex[:16]}',
        'eventType': clean_type,
        'timestamp': datetime.now(timezone.utc).isoformat(),
        'anonUserHash': anonymize_user_id(user_id),
        'subject': str(subject or 'TOAN').strip().upper(),
        'grade': str(grade or '12').strip(),
        'topic': str(topic or 'tong_hop').strip().lower(),
        'questionFormat': str(question_format or 'MULTIPLE_CHOICE').strip().upper(),
        'difficultyBucket': _difficulty_bucket(difficulty_bucket),
        'questionStem': _scrub_text(question_stem, known_names=known_names),
        'options': clean_opts[:4],
        'correctIndex': int(correct_index) if isinstance(correct_index, int) and 0 <= correct_index <= 3 else None,
        'shortAnswerCanonical': _scrub_text(short_answer_canonical, known_names=known_names),
        'verifiedSolution': _scrub_solution(verified_solution, known_names=known_names),
        'errorPattern': _scrub_text(error_pattern, known_names=known_names),
        'outcome': _scrub_text(outcome, known_names=known_names),
        'responseMs': max(0, int(response_ms)) if response_ms is not None else None,
        'hintCount': max(0, int(hint_count or 0)),
        'verifierPassed': passed,
        'symbolicChecked': bool(symbolic_checked),
        'rejectReasons': [str(r) for r in (reject_reasons or []) if str(r).strip()],
        'fixInstructions': _scrub_text(fix_instructions, known_names=known_names),
        'source': str(source or 'verified_bank').strip(),
    }


def append_training_event(
    record: dict[str, Any],
    *,
    log_path: Path | str | None = None,
) -> Path:
    target = Path(log_path) if log_path is not None else Path(
        os.environ.get('MINDCLOCK_TRAINING_LOG_PATH') or str(DEFAULT_EVENTS_LOG_PATH)
    )
    target.parent.mkdir(parents=True, exist_ok=True)
    with target.open('a', encoding='utf-8') as fh:
        fh.write(json.dumps(record, ensure_ascii=False) + '\n')
    return target


def log_verified_question_event(
    question_doc: dict[str, Any],
    *,
    verifier_passed: bool = True,
    symbolic_checked: bool = False,
    reject_reasons: list[str] | None = None,
    fix_instructions: str = '',
    outcome: str = '',
    response_ms: int | None = None,
    hint_count: int = 0,
    error_pattern: str = '',
    source: str = 'verified_bank',
    user_id: str | None = None,
    known_names: list[str] | tuple[str, ...] | None = None,
    log_path: Path | str | None = None,
) -> dict[str, Any]:
    sa = question_doc.get('shortAnswer') if isinstance(question_doc.get('shortAnswer'), dict) else {}
    rec = build_anonymized_training_event(
        event_type=('verified_question' if verifier_passed else 'rejected_question'),
        subject=str(question_doc.get('subject') or question_doc.get('subjectCode') or 'TOAN'),
        grade=str(question_doc.get('grade') or '12'),
        topic=str(question_doc.get('topic') or 'tong_hop'),
        question_format=str(question_doc.get('questionFormat') or 'MULTIPLE_CHOICE'),
        difficulty_bucket=question_doc.get('cognitiveLevel') or question_doc.get('difficultyTier') or 'TH',
        question_stem=str(question_doc.get('stem') or question_doc.get('prompt') or ''),
        options=[str(o) for o in (question_doc.get('options') or [])],
        correct_index=question_doc.get('correctIndex'),
        short_answer_canonical=str(sa.get('canonical') or ''),
        verified_solution=question_doc.get('solution') if isinstance(question_doc.get('solution'), dict) else {},
        error_pattern=error_pattern,
        outcome=outcome,
        response_ms=response_ms,
        hint_count=hint_count,
        verifier_passed=verifier_passed,
        symbolic_checked=symbolic_checked,
        reject_reasons=reject_reasons,
        fix_instructions=fix_instructions,
        source=source,
        user_id=user_id,
        known_names=known_names,
    )
    append_training_event(rec, log_path=log_path)
    return rec
