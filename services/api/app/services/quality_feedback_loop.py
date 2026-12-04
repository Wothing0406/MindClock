"""Vòng lặp tự học & đào thải câu hỏi quá dễ (`T136 §4` — `quality_feedback_loop.py`).

Cơ chế hoạt động:
1. Mỗi câu hỏi trong collection `generated_questions` luôn có:
   - `examYear`: năm thi THPT mục tiêu (`2026, 2027, 2028...`)
   - `attemptCount`: tổng số lượt học sinh đã làm
   - `correctCount`: tổng số lượt trả lời đúng hoàn toàn
   - `status`: `'ACTIVE'` | `'ARCHIVED_EASY'`
2. Sau mỗi lượt học sinh nộp bài (`record_question_attempt`), hệ thống cập nhật `attemptCount` & `correctCount`.
3. Hàm / Cronjob `sweep_and_archive_easy_questions`:
   - Kiểm tra mọi câu `ACTIVE` có `attemptCount >= 20` và `correctCount / attemptCount > 0.85`
   - Tự động chuyển `status = "ARCHIVED_EASY"` để ngừng phát trực tiếp và làm mốc nâng chuẩn độ khó.
4. Khi sinh đề mới cùng chuyên đề (`get_recent_archived_easy_examples` + `build_negative_examples_prompt_block`),
   truy vấn tối đa 2 câu `ARCHIVED_EASY` gần nhất đưa vào prompt làm `negative_examples` với chỉ thị bắt buộc:
   "Các câu sau đã quá dễ đối với học sinh hiện tại, hãy tạo câu hỏi có chiều sâu tư duy và độ bẫy cao hơn hẳn".
"""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

from app.services.firestore_bank_store import FirestoreBankStore

STATUS_ACTIVE = 'ACTIVE'
STATUS_ARCHIVED_EASY = 'ARCHIVED_EASY'

DEFAULT_MIN_ATTEMPTS = 20
DEFAULT_MAX_ACCURACY_RATIO = 0.85

NEGATIVE_EXAMPLES_DIRECTIVE_VI = (
    'Các câu sau đã quá dễ đối với học sinh hiện tại, '
    'hãy tạo câu hỏi có chiều sâu tư duy và độ bẫy cao hơn hẳn'
)


def normalize_grade_number(raw_grade: str) -> str:
    s = str(raw_grade or '12').strip()
    for g in ('12', '11', '10'):
        if g in s:
            return g
    return '12'


def ensure_generated_question_metadata(
    question_doc: dict[str, Any],
    *,
    exam_year: int,
) -> dict[str, Any]:
    out = dict(question_doc)
    attempts = max(0, int(out.get('attemptCount', 0) or 0))
    correct = max(0, min(attempts, int(out.get('correctCount', 0) or 0)))
    status = str(out.get('status') or STATUS_ACTIVE).strip().upper()
    if status not in {STATUS_ACTIVE, STATUS_ARCHIVED_EASY}:
        status = STATUS_ACTIVE
    out['examYear'] = int(out.get('examYear') or exam_year)
    out['attemptCount'] = attempts
    out['correctCount'] = correct
    out['accuracyRate'] = round(correct / attempts, 4) if attempts > 0 else 0.0
    out['status'] = status
    return out


def should_archive_as_too_easy(
    *,
    attempt_count: int,
    correct_count: int,
    min_attempts: int = DEFAULT_MIN_ATTEMPTS,
    max_accuracy_ratio: float = DEFAULT_MAX_ACCURACY_RATIO,
) -> bool:
    if attempt_count < min_attempts or attempt_count <= 0:
        return False
    return (correct_count / attempt_count) > max_accuracy_ratio


def record_question_attempt(
    store: FirestoreBankStore,
    *,
    question_id: str,
    is_correct: bool,
    min_attempts: int = DEFAULT_MIN_ATTEMPTS,
    max_accuracy_ratio: float = DEFAULT_MAX_ACCURACY_RATIO,
) -> dict[str, Any] | None:
    """Cập nhật `attemptCount`, `correctCount` sau khi học sinh làm bài và kiểm tra ngưỡng `ARCHIVED_EASY`."""
    clean_qid = str(question_id or '').strip()
    if not clean_qid:
        return None
    existing = store.get_document('generated_questions', clean_qid)
    if existing is None:
        return None

    attempts = int(existing.get('attemptCount', 0) or 0) + 1
    correct = int(existing.get('correctCount', 0) or 0) + (1 if is_correct else 0)
    accuracy = round(correct / attempts, 4)
    current_status = str(existing.get('status') or STATUS_ACTIVE).strip().upper()

    update_fields: dict[str, Any] = {
        'attemptCount': attempts,
        'correctCount': correct,
        'accuracyRate': accuracy,
        'lastAttemptAt': datetime.now(timezone.utc).isoformat(),
    }
    if current_status == STATUS_ACTIVE and should_archive_as_too_easy(
        attempt_count=attempts,
        correct_count=correct,
        min_attempts=min_attempts,
        max_accuracy_ratio=max_accuracy_ratio,
    ):
        update_fields['status'] = STATUS_ARCHIVED_EASY
        update_fields['archivedAt'] = datetime.now(timezone.utc).isoformat()
        update_fields['archivedReason'] = (
            f'Tỷ lệ đúng {accuracy * 100:.1f}% > {max_accuracy_ratio * 100:.0f}% sau {attempts} lượt làm'
        )

    return store.set_document('generated_questions', clean_qid, update_fields, merge=True)


def sweep_and_archive_easy_questions(
    store: FirestoreBankStore,
    *,
    min_attempts: int = DEFAULT_MIN_ATTEMPTS,
    max_accuracy_ratio: float = DEFAULT_MAX_ACCURACY_RATIO,
    batch_limit: int = 500,
) -> dict[str, Any]:
    """Hàm / Cronjob quét toàn bộ câu `ACTIVE` đủ số lượt làm (`attemptCount >= 20`)
    và chuyển `status = "ARCHIVED_EASY"` nếu `correctCount / attemptCount > 0.85`."""
    candidates = store.query_documents(
        'generated_questions',
        status=STATUS_ACTIVE,
        min_attempts=min_attempts,
        limit=batch_limit,
    )
    archived_ids: list[str] = []
    now_iso = datetime.now(timezone.utc).isoformat()

    for doc in candidates:
        qid = str(doc.get('questionId') or doc.get('id') or '').strip()
        if not qid:
            continue
        attempts = int(doc.get('attemptCount', 0) or 0)
        correct = int(doc.get('correctCount', 0) or 0)
        if should_archive_as_too_easy(
            attempt_count=attempts,
            correct_count=correct,
            min_attempts=min_attempts,
            max_accuracy_ratio=max_accuracy_ratio,
        ):
            acc = round(correct / attempts, 4)
            store.set_document(
                'generated_questions',
                qid,
                {
                    'status': STATUS_ARCHIVED_EASY,
                    'accuracyRate': acc,
                    'archivedAt': now_iso,
                    'archivedReason': (
                        f'Cron sweep: tỷ lệ đúng {acc * 100:.1f}% > {max_accuracy_ratio * 100:.0f}% '
                        f'({correct}/{attempts} lượt)'
                    ),
                },
                merge=True,
                commit=False,
            )
            archived_ids.append(qid)

    if archived_ids:
        store.db.commit()

    return {
        'scannedCount': len(candidates),
        'archivedCount': len(archived_ids),
        'archivedQuestionIds': archived_ids,
        'thresholdMinAttempts': min_attempts,
        'thresholdMaxAccuracy': max_accuracy_ratio,
        'sweptAt': now_iso,
    }


def get_recent_archived_easy_examples(
    store: FirestoreBankStore,
    *,
    subject: str,
    grade: str,
    topic: str | None = None,
    limit: int = 2,
) -> list[dict[str, Any]]:
    """Truy vấn tối đa `limit` (mặc định 2) câu `ARCHIVED_EASY` gần nhất của chuyên đề
    để làm `negative_examples` khi gọi Gemini sinh câu hỏi mới."""
    clean_subj = str(subject or 'TOAN').strip().upper()
    clean_grade = normalize_grade_number(grade)
    results: list[dict[str, Any]] = []

    if topic and topic.strip():
        results = store.query_documents(
            'generated_questions',
            subject=clean_subj,
            grade=clean_grade,
            topic=topic.strip(),
            status=STATUS_ARCHIVED_EASY,
            limit=limit,
            order_desc_updated=True,
        )
    if len(results) < limit:
        broader = store.query_documents(
            'generated_questions',
            subject=clean_subj,
            grade=clean_grade,
            status=STATUS_ARCHIVED_EASY,
            limit=limit * 2,
            order_desc_updated=True,
        )
        seen_ids = {str(x.get('questionId') or '') for x in results}
        for item in broader:
            qid = str(item.get('questionId') or '')
            if qid and qid not in seen_ids:
                results.append(item)
                seen_ids.add(qid)
            if len(results) >= limit:
                break

    return results[:limit]


def build_negative_examples_prompt_block(archived_examples: list[dict[str, Any]]) -> str:
    """Đóng gói `negative_examples` vào prompt sinh đề theo đúng chỉ thị sư phạm."""
    if not archived_examples:
        return ''
    lines = [f'{NEGATIVE_EXAMPLES_DIRECTIVE_VI}:']
    for idx, ex in enumerate(archived_examples[:2], start=1):
        stem = str(ex.get('stem') or ex.get('prompt') or '').strip()
        acc = float(ex.get('accuracyRate', 0.9) or 0.9) * 100.0
        attempts = int(ex.get('attemptCount', 20) or 20)
        lines.append(
            f'- Ví dụ quá dễ #{idx} (Học sinh làm đúng {acc:.0f}% trên {attempts} lượt): "{stem[:260]}"'
        )
    return '\n'.join(lines)
