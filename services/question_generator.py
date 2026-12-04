"""Entry-point chuẩn tại `services/question_generator.py` theo cấu trúc kiến trúc `T136`."""

from __future__ import annotations

from pathlib import Path
import sys

_API_DIR = Path(__file__).resolve().parent / 'api'
if str(_API_DIR) not in sys.path:
    sys.path.insert(0, str(_API_DIR))

from app.services.question_generator import (  # noqa: E402,F401
    FORMAT_MULTIPLE_CHOICE,
    FORMAT_SHORT_ANSWER,
    FORMAT_TRUE_FALSE,
    PACING_CURRENT_STUDYING,
    PACING_REVIEW_STUDIED,
    SUBJECT_LABELS_VI,
    build_generation_prompt_preview,
    canonical_subject_code,
    generate_exam_or_practice_set,
    get_qd764_subject_spec,
    grade_and_explain_submission,
    normalize_qd764_short_answer_text,
    resolve_topic_pacing_and_difficulty,
    validate_qd764_question_payload,
    validate_qd764_short_answer,
)

__all__ = [
    'FORMAT_MULTIPLE_CHOICE',
    'FORMAT_SHORT_ANSWER',
    'FORMAT_TRUE_FALSE',
    'PACING_CURRENT_STUDYING',
    'PACING_REVIEW_STUDIED',
    'SUBJECT_LABELS_VI',
    'build_generation_prompt_preview',
    'canonical_subject_code',
    'generate_exam_or_practice_set',
    'get_qd764_subject_spec',
    'grade_and_explain_submission',
    'normalize_qd764_short_answer_text',
    'resolve_topic_pacing_and_difficulty',
    'validate_qd764_question_payload',
    'validate_qd764_short_answer',
]
