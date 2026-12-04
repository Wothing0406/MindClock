"""Entry-point chuẩn tại `services/quality_feedback_loop.py` theo cấu trúc kiến trúc `T136`."""

from __future__ import annotations

from pathlib import Path
import sys

_API_DIR = Path(__file__).resolve().parent / 'api'
if str(_API_DIR) not in sys.path:
    sys.path.insert(0, str(_API_DIR))

from app.services.quality_feedback_loop import (  # noqa: E402,F401
    DEFAULT_MAX_ACCURACY_RATIO,
    DEFAULT_MIN_ATTEMPTS,
    NEGATIVE_EXAMPLES_DIRECTIVE_VI,
    STATUS_ACTIVE,
    STATUS_ARCHIVED_EASY,
    build_negative_examples_prompt_block,
    ensure_generated_question_metadata,
    get_recent_archived_easy_examples,
    normalize_grade_number,
    record_question_attempt,
    should_archive_as_too_easy,
    sweep_and_archive_easy_questions,
)

__all__ = [
    'DEFAULT_MAX_ACCURACY_RATIO',
    'DEFAULT_MIN_ATTEMPTS',
    'NEGATIVE_EXAMPLES_DIRECTIVE_VI',
    'STATUS_ACTIVE',
    'STATUS_ARCHIVED_EASY',
    'build_negative_examples_prompt_block',
    'ensure_generated_question_metadata',
    'get_recent_archived_easy_examples',
    'normalize_grade_number',
    'record_question_attempt',
    'should_archive_as_too_easy',
    'sweep_and_archive_easy_questions',
]
