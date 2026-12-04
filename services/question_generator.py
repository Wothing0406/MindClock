"""Public top-level module re-exporting MindClock's Live QĐ 764 Multi-Subject Question Generator (`T136` + `T137`)."""

from __future__ import annotations

from pathlib import Path
import sys

_API_DIR = Path(__file__).resolve().parents[1] / 'services' / 'api'
if str(_API_DIR) not in sys.path:
    sys.path.insert(0, str(_API_DIR))

from app.services.question_generator import (  # noqa: E402, F401
    FORMAT_MULTIPLE_CHOICE,
    FORMAT_SHORT_ANSWER,
    FORMAT_TRUE_FALSE,
    PACING_CURRENT_STUDYING,
    PACING_REVIEW_STUDIED,
    SUBJECT_ALIASES,
    SUBJECT_LABELS_VI,
    build_generation_prompt_preview,
    canonical_subject_code,
    compute_challenge_difficulty_tier,
    compute_question_dedup_signature,
    compute_text_embedding_64,
    cosine_similarity_vec,
    generate_exam_or_practice_set,
    get_qd764_subject_spec,
    grade_and_explain_submission,
    grade_handwritten_solution_with_vision,
    is_duplicate_in_user_history,
    normalize_qd764_short_answer_text,
    record_question_in_user_history,
    resolve_topic_pacing_and_difficulty,
    select_60_40_topic_plan,
    validate_anti_triviality,
    validate_qd764_question_payload,
    validate_qd764_short_answer,
)

__all__ = [
    'FORMAT_MULTIPLE_CHOICE',
    'FORMAT_SHORT_ANSWER',
    'FORMAT_TRUE_FALSE',
    'PACING_CURRENT_STUDYING',
    'PACING_REVIEW_STUDIED',
    'SUBJECT_ALIASES',
    'SUBJECT_LABELS_VI',
    'build_generation_prompt_preview',
    'canonical_subject_code',
    'compute_challenge_difficulty_tier',
    'compute_question_dedup_signature',
    'compute_text_embedding_64',
    'cosine_similarity_vec',
    'generate_exam_or_practice_set',
    'get_qd764_subject_spec',
    'grade_and_explain_submission',
    'grade_handwritten_solution_with_vision',
    'is_duplicate_in_user_history',
    'normalize_qd764_short_answer_text',
    'record_question_in_user_history',
    'resolve_topic_pacing_and_difficulty',
    'select_60_40_topic_plan',
    'validate_anti_triviality',
    'validate_qd764_question_payload',
    'validate_qd764_short_answer',
]
