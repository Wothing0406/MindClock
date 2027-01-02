"""Xuất dữ liệu đã kiểm định & ẩn danh sang `train_sft.jsonl` và `train_critic.jsonl` (`T222`).

Cách chạy:
  services/api/.venv/Scripts/python.exe scripts/export_dataset.py
  services/api/.venv/Scripts/python.exe scripts/export_dataset.py --input path/to/events.jsonl --out-dir path/to/out
  services/api/.venv/Scripts/python.exe scripts/export_dataset.py --include-bank --out-dir path/to/out
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
API_DIR = ROOT / 'services' / 'api'
if str(API_DIR) not in sys.path:
    sys.path.insert(0, str(API_DIR))

from app.services.training_event_logger import DEFAULT_EVENTS_LOG_PATH, log_verified_question_event  # noqa: E402

SYSTEM_SFT_PROMPT = (
    'Bạn là trợ giảng THPT MindClock chuẩn chương trình GDPT 2018 và cấu trúc đề QĐ 764. '
    'Trả lời tiếng Việt tự nhiên, rõ từng bước, không dùng từ ngữ kỹ thuật hệ thống.'
)


def _format_question_prompt(rec: dict[str, Any]) -> str:
    lines = [
        f"Môn: {rec.get('subject', 'TOAN')} | Khối: {rec.get('grade', '12')} | "
        f"Chủ đề: {rec.get('topic', 'tong_hop')} | Mức độ: {rec.get('difficultyBucket', 'TH')} | "
        f"Định dạng: {rec.get('questionFormat', 'MULTIPLE_CHOICE')}",
        f"Đề bài: {rec.get('questionStem', '')}",
    ]
    opts = rec.get('options') or []
    if opts:
        labels = ('A', 'B', 'C', 'D')
        for idx, opt in enumerate(opts[:4]):
            lines.append(f'{labels[idx]}. {opt}')
    return '\n'.join(lines)


def _format_solution_assistant(rec: dict[str, Any]) -> str:
    parts: list[str] = []
    q_fmt = str(rec.get('questionFormat') or '').upper()
    if q_fmt in {'MULTIPLE_CHOICE', 'MCQ_4'} and isinstance(rec.get('correctIndex'), int):
        labels = ('A', 'B', 'C', 'D')
        parts.append(f"Đáp án đúng: {labels[rec['correctIndex']]}")
    elif q_fmt in {'SHORT_ANSWER', 'SHORT_4CHAR'} and rec.get('shortAnswerCanonical'):
        parts.append(f"Đáp số: {rec['shortAnswerCanonical']}")
    sol = rec.get('verifiedSolution') if isinstance(rec.get('verifiedSolution'), dict) else {}
    if sol.get('coreMethodVi'):
        parts.append(f"Hướng làm: {sol['coreMethodVi']}")
    for step in (sol.get('stepByStepVi') or []):
        parts.append(str(step))
    if sol.get('keyFormulaVi'):
        parts.append(f"Công thức trọng tâm: {sol['keyFormulaVi']}")
    return '\n'.join(p for p in parts if p).strip()


def load_events_jsonl(input_path: Path) -> list[dict[str, Any]]:
    if not input_path.is_file():
        return []
    rows: list[dict[str, Any]] = []
    for raw_line in input_path.read_text(encoding='utf-8').splitlines():
        line = raw_line.strip()
        if not line:
            continue
        try:
            obj = json.loads(line)
        except json.JSONDecodeError:
            continue
        if isinstance(obj, dict):
            rows.append(obj)
    return rows


def collect_verified_bank_events(limit_per_subject: int = 6) -> list[dict[str, Any]]:
    """Thu thập mẫu câu chuẩn từ kho cục bộ (gắn nhãn `source=verified_bank`) khi cần seed dataset."""
    from sqlalchemy import create_engine
    from sqlalchemy.orm import sessionmaker

    from app.db.base import Base
    from app.services.ai_dual_pass_verifier import verify_question_dual_pass
    from app.services.boss_arena_service import THPT_SUBJECT_BOSS_ROSTER, create_boss_encounter_bundle
    from app.services.firestore_bank_store import FirestoreBankStore

    eng = create_engine('sqlite:///:memory:')
    Base.metadata.create_all(bind=eng)
    db = sessionmaker(bind=eng)()
    store = FirestoreBankStore(db)
    events: list[dict[str, Any]] = []
    try:
        for subj in THPT_SUBJECT_BOSS_ROSTER.keys():
            bundle = create_boss_encounter_bundle(
                store,
                subject_code=subj,
                grade_level='Lớp 12',
                user_id='dataset_export_seed',
                question_count=limit_per_subject,
                prefer_live_gemini=False,
            )
            for q in bundle['questions']:
                verdict = verify_question_dual_pass(q, subject_code=subj, strict_image_honesty=True)
                sa = q.get('shortAnswer') if isinstance(q.get('shortAnswer'), dict) else {}
                events.append(
                    {
                        'eventId': f"seed_{q.get('questionId', subj)}",
                        'eventType': 'verified_question' if verdict.passed else 'rejected_question',
                        'anonUserHash': 'u_seed_bank',
                        'subject': subj,
                        'grade': str(q.get('grade') or '12'),
                        'topic': str(q.get('topic') or 'tong_hop'),
                        'questionFormat': str(q.get('questionFormat') or 'MULTIPLE_CHOICE'),
                        'difficultyBucket': str(q.get('cognitiveLevel') or 'TH'),
                        'questionStem': str(q.get('stem') or ''),
                        'options': [str(o) for o in (q.get('options') or [])],
                        'correctIndex': q.get('correctIndex'),
                        'shortAnswerCanonical': str(sa.get('canonical') or ''),
                        'verifiedSolution': q.get('solution') if isinstance(q.get('solution'), dict) else {},
                        'verifierPassed': bool(verdict.passed),
                        'symbolicChecked': bool(verdict.symbolic_checked),
                        'rejectReasons': list(verdict.error_codes),
                        'fixInstructions': str(verdict.fix_instructions or ''),
                        'source': 'verified_bank',
                    }
                )
    finally:
        db.close()
        eng.dispose()
    return events


def export_datasets(
    events: list[dict[str, Any]],
    *,
    out_dir: Path,
) -> dict[str, Any]:
    out_dir.mkdir(parents=True, exist_ok=True)
    sft_path = out_dir / 'train_sft.jsonl'
    critic_path = out_dir / 'train_critic.jsonl'

    sft_rows: list[dict[str, Any]] = []
    critic_rows: list[dict[str, Any]] = []

    verified_by_subject: dict[str, list[dict[str, Any]]] = {}
    rejected_events: list[dict[str, Any]] = []

    for rec in events:
        if not rec.get('questionStem'):
            continue
        passed = bool(rec.get('verifierPassed'))
        subj = str(rec.get('subject') or 'TOAN').upper()
        if passed:
            verified_by_subject.setdefault(subj, []).append(rec)
            assistant_txt = _format_solution_assistant(rec)
            if assistant_txt:
                sft_rows.append(
                    {
                        'messages': [
                            {'role': 'system', 'content': SYSTEM_SFT_PROMPT},
                            {'role': 'user', 'content': _format_question_prompt(rec)},
                            {'role': 'assistant', 'content': assistant_txt},
                        ],
                        'metadata': {
                            'subject': subj,
                            'grade': rec.get('grade', '12'),
                            'topic': rec.get('topic', 'tong_hop'),
                            'questionFormat': rec.get('questionFormat', 'MULTIPLE_CHOICE'),
                            'difficultyBucket': rec.get('difficultyBucket', 'TH'),
                            'symbolicChecked': bool(rec.get('symbolicChecked', False)),
                            'anonUserHash': rec.get('anonUserHash', 'anon_unknown'),
                            'source': rec.get('source', 'verified_bank'),
                        },
                    }
                )
        else:
            rejected_events.append(rec)

    # Xây cặp Critic (chosen=đạt kiểm định, rejected=bị đánh trượt)
    for bad in rejected_events:
        subj = str(bad.get('subject') or 'TOAN').upper()
        peers = verified_by_subject.get(subj) or next(iter(verified_by_subject.values()), [])
        if not peers:
            continue
        good = peers[len(critic_rows) % len(peers)]
        critic_rows.append(
            {
                'prompt': (
                    f'Kiểm định câu hỏi môn {subj} theo chuẩn QĐ 764: '
                    'chọn bản đạt chất lượng và chỉ rõ lỗi của bản còn lại.'
                ),
                'chosen': _format_question_prompt(good),
                'rejected': _format_question_prompt(bad),
                'errorCodes': list(bad.get('rejectReasons') or []),
                'fixInstructions': str(bad.get('fixInstructions') or ''),
                'metadata': {
                    'subject': subj,
                    'source': bad.get('source', 'verified_bank'),
                },
            }
        )

    # Nếu chưa có sự kiện reject thật trong log, xuất thêm các cặp đối chiếu critic rỗng lỗi rõ ràng
    # từ chính mẫu verified (được gắn nhãn synthetic_adversarial để không nhầm với log người dùng).
    if not critic_rows and sft_rows:
        for subj, group in list(verified_by_subject.items())[:4]:
            good = group[0]
            critic_rows.append(
                {
                    'prompt': f'Kiểm định câu hỏi môn {subj} theo chuẩn QĐ 764 (trả lời ngắn <= 4 ký tự, tách CN/NN, không từ kỹ thuật).',
                    'chosen': _format_question_prompt(good),
                    'rejected': (
                        f"Môn: {subj} | Định dạng: SHORT_ANSWER\n"
                        'Đề bài: Tính biểu thức LaTeX sau (đáp số: 123456).'
                    ),
                    'errorCodes': ['QD764_SHORT_ANSWER_EXCEEDS_4_CHARS', 'TECHNICAL_JARGON_IN_STUDENT_COPY'],
                    'fixInstructions': 'Rút đáp số ngắn về tối đa 4 ký tự và xóa từ kỹ thuật khỏi đề.',
                    'metadata': {
                        'subject': subj,
                        'source': 'synthetic_adversarial',
                    },
                }
            )

    with sft_path.open('w', encoding='utf-8') as fh:
        for row in sft_rows:
            fh.write(json.dumps(row, ensure_ascii=False) + '\n')
    with critic_path.open('w', encoding='utf-8') as fh:
        for row in critic_rows:
            fh.write(json.dumps(row, ensure_ascii=False) + '\n')

    return {
        'eventsInput': len(events),
        'sftCount': len(sft_rows),
        'criticCount': len(critic_rows),
        'sftPath': str(sft_path),
        'criticPath': str(critic_path),
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description='Export anonymized verified MindClock datasets to JSONL.')
    parser.add_argument('--input', type=Path, default=DEFAULT_EVENTS_LOG_PATH, help='Input events JSONL path')
    parser.add_argument(
        '--out-dir',
        type=Path,
        default=API_DIR / 'data' / 'training_events' / 'exported',
        help='Output directory for train_sft.jsonl and train_critic.jsonl',
    )
    parser.add_argument(
        '--include-bank',
        action='store_true',
        help='Include verified deterministic bank questions if input log is small/empty',
    )
    args = parser.parse_args(argv)

    events = load_events_jsonl(args.input)
    if args.include_bank or not events:
        events.extend(collect_verified_bank_events())
    summary = export_datasets(events, out_dir=args.out_dir)
    print(json.dumps(summary, ensure_ascii=False, indent=2))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
