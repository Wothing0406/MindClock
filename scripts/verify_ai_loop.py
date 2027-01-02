"""Kiểm chứng vòng lặp AI Dual-Pass, chống lặp 30 câu Boss, tách CN/NN & khóa hình theo môn (`T221`).

Chạy hoàn toàn deterministic / mock (không đốt quota `GEMINI_API_KEY`):
  C:\\...\\services\\api\\.venv\\Scripts\\python.exe scripts/verify_ai_loop.py
"""

from __future__ import annotations

from collections import Counter
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
API_DIR = ROOT / 'services' / 'api'
if str(API_DIR) not in sys.path:
    sys.path.insert(0, str(API_DIR))

from sqlalchemy import create_engine  # noqa: E402
from sqlalchemy.orm import sessionmaker  # noqa: E402

from app.db.base import Base  # noqa: E402
from app.services.ai_dual_pass_verifier import (  # noqa: E402
    run_dual_pass_generation,
    verify_question_dual_pass,
)
from app.services.boss_arena_service import create_boss_encounter_bundle  # noqa: E402
from app.services.diagram_spec_service import infer_question_diagram_spec  # noqa: E402
from app.services.firestore_bank_store import FirestoreBankStore  # noqa: E402


def _build_memory_store() -> tuple[FirestoreBankStore, object]:
    eng = create_engine('sqlite:///:memory:')
    Base.metadata.create_all(bind=eng)
    db = sessionmaker(bind=eng)()
    return FirestoreBankStore(db), eng


def main() -> int:
    failures: list[str] = []

    # TEST 1: 3x10 (= 30) câu Boss liên tiếp cùng user_id cho 5 môn trọng điểm
    print('=== TEST 1: Boss 3x10 (30 câu) dedup & subject separation ===')
    store, eng = _build_memory_store()
    try:
        for subj in ('HOA_HOC', 'VAT_LY', 'TOAN', 'CONG_NGHE_CN', 'CONG_NGHE_NN'):
            questions: list[dict] = []
            for _ in range(3):
                bundle = create_boss_encounter_bundle(
                    store,
                    subject_code=subj,
                    grade_level='Lớp 12',
                    user_id='verify_ai_loop_u1',
                    question_count=10,
                    prefer_live_gemini=False,
                )
                questions.extend(bundle['questions'])
            stems = [q['stem'].strip() for q in questions]
            cnt = Counter(stems)
            unique_n = len(cnt)
            max_rep = max(cnt.values()) if cnt else 0
            topics = Counter(q['topic'] for q in questions)
            top_topic, top_count = topics.most_common(1)[0]
            diags = Counter((q.get('diagramSpec') or {}).get('kind') for q in questions if q.get('diagramSpec'))
            print(
                f'  {subj}: unique={unique_n}/30 max_rep={max_rep} '
                f'top_topic={top_topic}:{top_count}/30 diags={dict(diags)}'
            )
            if unique_n < 25:
                failures.append(f'{subj}: unique={unique_n}/30 < 25')
            if max_rep >= 3:
                failures.append(f'{subj}: max_rep={max_rep} >= 3')
            if top_count > 15:
                failures.append(f'{subj}: top_topic={top_topic} ({top_count}/30 > 50%)')

            if subj == 'CONG_NGHE_CN' and 'ph_scale_bar' in diags:
                failures.append('CONG_NGHE_CN leaked ph_scale_bar diagram')
            if subj == 'CONG_NGHE_NN' and 'three_phase_circuit' in diags:
                failures.append('CONG_NGHE_NN leaked three_phase_circuit diagram')
            for q in questions:
                verdict = verify_question_dual_pass(
                    q,
                    subject_code=subj,
                    strict_image_honesty=True,
                )
                if not verdict.passed:
                    failures.append(f'{subj} generated item failed verifier: {verdict.error_codes}')
                    break
    finally:
        eng.dispose()

    # TEST 2: Bơm cố tình các câu lỗi -> Verifier bắt buộc phải đánh trượt
    print('=== TEST 2: Intentional bad payloads rejected by Dual-Pass Verifier ===')
    bad_cases = [
        (
            'short_answer_6_chars',
            'TOAN',
            {
                'questionFormat': 'SHORT_ANSWER',
                'stem': 'Tính giá trị biểu thức 1000 + 2345.',
                'shortAnswer': {'canonical': '123456', 'roundingRuleVi': 'Điền số nguyên.'},
                'solution': {'stepByStepVi': ['Bước 1: Cộng trực tiếp.']},
            },
            'QD764_SHORT_ANSWER_EXCEEDS_4_CHARS',
        ),
        (
            'missing_required_image',
            'TOAN',
            {
                'questionFormat': 'MULTIPLE_CHOICE',
                'stem': 'Quan sát hình vẽ bên dưới và cho biết hàm số có bao nhiêu cực trị?',
                'options': ['0', '1', '2', '3'],
                'correctIndex': 2,
                'needs_image': False,
                'diagramSpec': None,
                'solution': {'stepByStepVi': ['Bước 1: Đếm điểm đổi dấu.']},
            },
            'MISSING_REQUIRED_IMAGE',
        ),
        (
            'cn_nn_branch_mix',
            'CONG_NGHE_CN',
            {
                'questionFormat': 'MULTIPLE_CHOICE',
                'stem': 'Đất trồng lúa có pH = 4,2 bị chua nặng cần bón vôi nông nghiệp.',
                'options': ['Bón vôi', 'Bón đạm', 'Tưới mặn', 'Không bón'],
                'correctIndex': 0,
                'solution': {'stepByStepVi': ['Bước 1: Đất chua cần vôi.']},
            },
            'CONG_NGHE_BRANCH_MIX_AGRI_IN_CN',
        ),
    ]
    for label, subj, payload, expected_code in bad_cases:
        v = verify_question_dual_pass(payload, subject_code=subj, strict_image_honesty=True)
        print(f'  {label}: passed={v.passed} codes={v.error_codes}')
        if v.passed or expected_code not in v.error_codes:
            failures.append(f'{label}: expected {expected_code}, got passed={v.passed} codes={v.error_codes}')

    # TEST 3: Mô phỏng mất API key / lỗi mạng -> rơi êm về verified_bank (không crash 500)
    print('=== TEST 3: Graceful fallback on missing API key / quota error ===')

    def _broken_gen(_fix: str) -> dict:
        raise RuntimeError('GEMINI_API_KEY missing')

    def _safe_bank() -> dict:
        return {
            'questionFormat': 'MULTIPLE_CHOICE',
            'stem': 'Đơn vị của cảm ứng từ B trong hệ SI là gì?',
            'options': ['Tesla (T)', 'Weber (Wb)', 'Henry (H)', 'Volt (V)'],
            'correctIndex': 0,
            'diagramSpec': None,
            'solution': {'stepByStepVi': ['Bước 1: Theo hệ SI, B đo bằng Tesla (T).']},
        }

    fb_item, meta = run_dual_pass_generation(
        subject_code='VAT_LY',
        generator_fn=_broken_gen,
        verified_bank_fn=_safe_bank,
        max_retries=2,
    )
    print(f'  fallback_source={meta["source"]} needsImage={fb_item["needsImage"]}')
    if meta['source'] != 'verified_bank_fallback' or fb_item['needsImage'] is not False:
        failures.append(f'Unexpected fallback meta: {meta}')

    # TEST 4: Khóa sơ đồ backend theo subjectCode (QA-002)
    print('=== TEST 4: Strict diagram subject locks ===')
    if infer_question_diagram_spec({'subject': 'HOA_HOC', 'stem': 'Đun nóng nước', 'diagramSpec': {'kind': 'heating_curve', 'params': {'tStart': 20}}}) is not None:
        failures.append('HOA_HOC accepted heating_curve existing_spec')
    if infer_question_diagram_spec({'subject': 'HOA_HOC', 'stem': 'Một bồn hóa chất hình trụ bán kính r'}) is not None:
        failures.append('HOA_HOC accepted cylinder_cone')
    if infer_question_diagram_spec({'subject': 'TOAN', 'stem': 'Giải phương trình 2^x = 8.'}) is not None:
        failures.append('TOAN drew spurious graph for 2^x = 8')

    if failures:
        print('\nVERIFY_AI_LOOP FAILED:')
        for f in failures:
            print('  - ' + f)
        return 1

    print('\nVERIFY_AI_LOOP PASS (ALL CHECKS GREEN)')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
