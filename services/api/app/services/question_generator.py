"""Engine sinh đề Live chuẩn cấu trúc QĐ 764/QĐ-BGDĐT cho toàn bộ nhóm môn THPT
kèm Phân hóa độ khó theo tiến độ năm học & Chấm chữa đề chi tiết (`T136 §3`).

Định dạng bắt buộc theo từng nhóm môn (QĐ 764/QĐ-BGDĐT):
- `TOAN`: Đủ 3 phần `MULTIPLE_CHOICE` (4 chọn 1), `TRUE_FALSE` (1 đề dẫn + 4 mệnh đề a,b,c,d),
  `SHORT_ANSWER` (đáp án số tối đa 4 ký tự gồm chữ số, `-`, `,`, có `roundingRuleVi` rõ ràng).
- `VAT_LY`, `HOA_HOC`, `SINH_HOC`, `TIN_HOC`, `CONG_NGHE`: Đủ 3 phần (`MULTIPLE_CHOICE`,
  `TRUE_FALSE`, `SHORT_ANSWER` tối đa 4 ký tự).
- `LICH_SU`, `DIA_LY`, `GDKT_PL`: Chỉ gồm 2 phần `MULTIPLE_CHOICE` và `TRUE_FALSE`
  (bắt buộc có `contextPassageVi` là đoạn tư liệu gốc / bảng số liệu / tình huống dẫn nhập; 0 câu `SHORT_ANSWER`).
- `TIENG_ANH`: Chỉ gồm `MULTIPLE_CHOICE` theo chuẩn đề mới (đọc hiểu, sắp xếp hội thoại/đoạn văn `a-b-c-d-e`,
  điền khuyết thông báo/tờ rơi).
"""

from __future__ import annotations

from datetime import date, datetime, timezone
import hashlib
import json
import logging
import re
from typing import Any
import uuid

import httpx

from app.config import Settings, get_settings
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.gemini_service import _extract_candidate_text, _parse_json_object
from app.services.quality_feedback_loop import (
    STATUS_ACTIVE,
    build_negative_examples_prompt_block,
    ensure_generated_question_metadata,
    get_recent_archived_easy_examples,
    normalize_grade_number,
    record_question_attempt,
)

logger = logging.getLogger(__name__)

FORMAT_MULTIPLE_CHOICE = 'MULTIPLE_CHOICE'
FORMAT_TRUE_FALSE = 'TRUE_FALSE'
FORMAT_SHORT_ANSWER = 'SHORT_ANSWER'

PACING_CURRENT_STUDYING = 'CURRENT_STUDYING'
PACING_REVIEW_STUDIED = 'REVIEW_STUDIED'

SHORT_ANSWER_QD764_RE = re.compile(r'^-?[0-9]+(?:,[0-9]+)?$')

SUBJECT_ALIASES: dict[str, str] = {
    'MATH': 'TOAN',
    'TOAN': 'TOAN',
    'PHYSICS': 'VAT_LY',
    'VAT_LI': 'VAT_LY',
    'VAT_LY': 'VAT_LY',
    'CHEMISTRY': 'HOA_HOC',
    'HOA_HOC': 'HOA_HOC',
    'BIOLOGY': 'SINH_HOC',
    'SINH_HOC': 'SINH_HOC',
    'INFORMATICS': 'TIN_HOC',
    'TIN_HOC': 'TIN_HOC',
    'TECHNOLOGY': 'CONG_NGHE',
    'CONG_NGHE': 'CONG_NGHE',
    'HISTORY': 'LICH_SU',
    'LICH_SU': 'LICH_SU',
    'GEOGRAPHY': 'DIA_LY',
    'DIA_LY': 'DIA_LY',
    'GDCD': 'GDKT_PL',
    'GDKT&PL': 'GDKT_PL',
    'GDKT_PL': 'GDKT_PL',
    'CIVIC_EDUCATION': 'GDKT_PL',
    'ENGLISH': 'TIENG_ANH',
    'TIENG_ANH': 'TIENG_ANH',
}

SUBJECT_LABELS_VI: dict[str, str] = {
    'TOAN': 'Toán',
    'VAT_LY': 'Vật lí',
    'HOA_HOC': 'Hóa học',
    'SINH_HOC': 'Sinh học',
    'TIN_HOC': 'Tin học',
    'CONG_NGHE': 'Công nghệ',
    'LICH_SU': 'Lịch sử',
    'DIA_LY': 'Địa lí',
    'GDKT_PL': 'Giáo dục Kinh tế & Pháp luật',
    'TIENG_ANH': 'Tiếng Anh',
}


def canonical_subject_code(raw: str) -> str:
    clean = str(raw or 'TOAN').strip().upper()
    return SUBJECT_ALIASES.get(clean, 'TOAN')


def get_qd764_subject_spec(subject_code: str) -> dict[str, Any]:
    """Trả về đặc tả cấu trúc đề chuẩn QĐ 764/QĐ-BGDĐT theo đúng nhóm môn."""
    subj = canonical_subject_code(subject_code)
    if subj == 'TOAN':
        return {
            'subject': subj,
            'subjectLabelVi': SUBJECT_LABELS_VI[subj],
            'groupCode': 'MATH_3PART',
            'allowedFormats': [FORMAT_MULTIPLE_CHOICE, FORMAT_TRUE_FALSE, FORMAT_SHORT_ANSWER],
            'shortAnswerMaxChars': 4,
            'requiresSourcePassageForTF': False,
        }
    if subj in {'VAT_LY', 'HOA_HOC', 'SINH_HOC', 'TIN_HOC', 'CONG_NGHE'}:
        return {
            'subject': subj,
            'subjectLabelVi': SUBJECT_LABELS_VI[subj],
            'groupCode': 'SCIENCE_TECH_3PART',
            'allowedFormats': [FORMAT_MULTIPLE_CHOICE, FORMAT_TRUE_FALSE, FORMAT_SHORT_ANSWER],
            'shortAnswerMaxChars': 4,
            'requiresSourcePassageForTF': False,
        }
    if subj in {'LICH_SU', 'DIA_LY', 'GDKT_PL'}:
        return {
            'subject': subj,
            'subjectLabelVi': SUBJECT_LABELS_VI[subj],
            'groupCode': 'SOCIAL_2PART',
            'allowedFormats': [FORMAT_MULTIPLE_CHOICE, FORMAT_TRUE_FALSE],
            'shortAnswerMaxChars': 0,
            'requiresSourcePassageForTF': True,
        }
    return {
        'subject': 'TIENG_ANH',
        'subjectLabelVi': SUBJECT_LABELS_VI['TIENG_ANH'],
        'groupCode': 'ENGLISH_NEW_MCQ',
        'allowedFormats': [FORMAT_MULTIPLE_CHOICE],
        'shortAnswerMaxChars': 0,
        'requiresSourcePassageForTF': True,
        'englishArchetypes': [
            'ANNOUNCEMENT_LEAFLET_CLOZE',
            'DIALOGUE_PARAGRAPH_ARRANGEMENT',
            'READING_COMPREHENSION',
        ],
    }


def normalize_qd764_short_answer_text(raw: str) -> str:
    s = str(raw or '').strip().replace(' ', '').replace('.', ',')
    while ',' in s and s.endswith('0'):
        s = s[:-1]
    if s.endswith(','):
        s = s[:-1]
    return s


def validate_qd764_short_answer(raw: str) -> tuple[bool, str]:
    """Kiểm tra quy tắc phiếu tô Trả lời ngắn QĐ 764: tối đa 4 ký tự (gồm cả `-` và `,`)."""
    norm = normalize_qd764_short_answer_text(raw)
    if not norm or len(norm) > 4:
        return False, norm
    if not SHORT_ANSWER_QD764_RE.fullmatch(norm):
        return False, norm
    return True, norm


def _compute_fallback_exam_year(ref_date: date | None = None) -> tuple[int, int, str]:
    d = ref_date or datetime.now(timezone.utc).date()
    if d.month >= 9:
        start_y = d.year
        exam_y = d.year + 1
    else:
        start_y = d.year - 1
        exam_y = d.year
    school_start = date(start_y, 9, 5)
    week = max(1, min(37, ((d - school_start).days // 7) + 1)) if d >= school_start else 1
    return exam_y, week, f'{start_y}-{exam_y}'


def resolve_topic_pacing_and_difficulty(
    store: FirestoreBankStore,
    *,
    subject: str,
    grade: str,
    topic: str | None = None,
    force_review_studied: bool = False,
    ref_date: date | None = None,
) -> dict[str, Any]:
    """Đối chiếu chuyên đề người học chọn với `curriculum_pacing/latest` và `exam_blueprints/{year}`:
    - `CURRENT_STUDYING`: Mức `7.0-8.5` (Thông hiểu – Vận dụng).
    - `REVIEW_STUDIED` (chuyên đề cũ đã học): Bắt buộc nâng lên `8.5-9.5+` (Vận dụng – Vận dụng cao,
      lồng ghép bối cảnh thực tế năm hiện tại, nhiều bước tư duy tổng hợp).
    """
    subj = canonical_subject_code(subject)
    g_num = normalize_grade_number(grade)
    pacing_doc = store.get_document('curriculum_pacing', 'latest')

    if pacing_doc is None:
        exam_year, school_week, acad_year = _compute_fallback_exam_year(ref_date)
        # Tự động dựng ma trận chuẩn từ module sync nếu DB mới tinh chưa chạy cron
        try:
            from pathlib import Path
            import sys

            scripts_dir = Path(__file__).resolve().parents[4] / 'scripts'
            if str(scripts_dir) not in sys.path:
                sys.path.insert(0, str(scripts_dir))
            from sync_curriculum_and_blueprint import build_baseline_pacing_matrix  # type: ignore[import-not-found]

            grades_matrix = build_baseline_pacing_matrix(school_week)
        except Exception:
            grades_matrix = {}
        pacing_doc = {
            'academicYear': acad_year,
            'targetExamYear': exam_year,
            'schoolWeek': school_week,
            'grades': grades_matrix,
        }

    exam_year = int(pacing_doc.get('targetExamYear') or _compute_fallback_exam_year(ref_date)[0])
    school_week = int(pacing_doc.get('schoolWeek') or 14)
    blueprint_doc = store.get_document('exam_blueprints', str(exam_year)) or {}
    real_contexts = list(blueprint_doc.get('realWorldContexts') or [])
    chosen_context = (
        real_contexts[school_week % len(real_contexts)]
        if real_contexts
        else f'Bối cảnh thực tiễn kinh tế – công nghệ Việt Nam năm học {exam_year - 1}–{exam_year}'
    )

    subj_pacing = ((pacing_doc.get('grades') or {}).get(g_num) or {}).get(subj) or {}
    studied_list: list[dict[str, Any]] = list(subj_pacing.get('studiedTopics') or [])
    current_list: list[dict[str, Any]] = list(subj_pacing.get('currentTopics') or [])

    req_topic = (topic or '').strip()
    matched_title_vi = ''
    pacing_state = PACING_CURRENT_STUDYING

    if force_review_studied:
        pacing_state = PACING_REVIEW_STUDIED
        if not req_topic and studied_list:
            req_topic = str(studied_list[-1].get('topicId') or '')
            matched_title_vi = str(studied_list[-1].get('titleVi') or '')
    elif req_topic:
        req_low = req_topic.lower()
        for item in studied_list:
            tid = str(item.get('topicId') or '')
            ttitle = str(item.get('titleVi') or '')
            if req_low == tid.lower() or req_low in tid.lower() or req_low in ttitle.lower():
                pacing_state = PACING_REVIEW_STUDIED
                req_topic = tid
                matched_title_vi = ttitle
                break
        if not matched_title_vi:
            for item in current_list:
                tid = str(item.get('topicId') or '')
                ttitle = str(item.get('titleVi') or '')
                if req_low == tid.lower() or req_low in tid.lower() or req_low in ttitle.lower():
                    pacing_state = PACING_CURRENT_STUDYING
                    req_topic = tid
                    matched_title_vi = ttitle
                    break
    else:
        if current_list:
            req_topic = str(current_list[0].get('topicId') or '')
            matched_title_vi = str(current_list[0].get('titleVi') or '')
            pacing_state = PACING_CURRENT_STUDYING
        elif studied_list:
            req_topic = str(studied_list[-1].get('topicId') or '')
            matched_title_vi = str(studied_list[-1].get('titleVi') or '')
            pacing_state = PACING_REVIEW_STUDIED

    if not req_topic:
        req_topic = f'{subj.lower()}_{g_num}_trong_tam'
    if not matched_title_vi:
        matched_title_vi = f'Chuyên đề {SUBJECT_LABELS_VI[subj]} Khối {g_num}'

    if pacing_state == PACING_REVIEW_STUDIED:
        score_band = '8.5-9.5+'
        difficulty_label_vi = (
            'Vận dụng – Vận dụng cao (8,5 – 9,5+ điểm · Ôn tập chuyên đề đã học nâng cao)'
        )
    else:
        score_band = '7.0-8.5'
        difficulty_label_vi = (
            'Thông hiểu – Vận dụng (7,0 – 8,5 điểm · Bám sát bài đang học trên lớp)'
        )

    return {
        'examYear': exam_year,
        'schoolWeek': school_week,
        'subject': subj,
        'grade': g_num,
        'topic': req_topic,
        'topicTitleVi': matched_title_vi,
        'pacingState': pacing_state,
        'targetScoreBand': score_band,
        'difficultyLabelVi': difficulty_label_vi,
        'realWorldContextVi': chosen_context,
    }


def _build_verified_qd764_fallback_item(
    *,
    subject: str,
    grade: str,
    topic: str,
    topic_title_vi: str,
    q_format: str,
    pacing_state: str,
    score_band: str,
    exam_year: int,
    real_context_vi: str,
    variant_slot: int = 0,
) -> dict[str, Any]:
    """Ngân hàng đề chuẩn QĐ 764 đã kiểm chứng toán học/khoa học cho đầy đủ cả 4 nhóm môn
    (dùng khi Gemini offline/timeout hoặc khi Gemini sinh sai định dạng QĐ 764)."""
    is_review_vdc = pacing_state == PACING_REVIEW_STUDIED
    tag_prefix = f'[Thực tiễn {exam_year} · Ôn tập 8,5–9,5+đ] ' if is_review_vdc else ''

    # -------------------- 1. TOÁN (3 PHẦN) --------------------
    if subject == 'TOAN':
        if q_format == FORMAT_MULTIPLE_CHOICE:
            if is_review_vdc:
                return {
                    'questionFormat': FORMAT_MULTIPLE_CHOICE,
                    'examPart': 1,
                    'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án lựa chọn',
                    'contextPassageVi': '',
                    'stem': (
                        f'{tag_prefix}Trong mô hình tối ưu chi phí vận hành trạm sạc năm {exam_year}, '
                        'hàm chi phí biên được xấp xỉ bởi đồ thị y = [√(x² + 16) - 4] / (x² - 5x + 6). '
                        'Tổng số đường tiệm cận đứng và tiệm cận ngang của đồ thị hàm số này là:'
                    ),
                    'options': ['3', '2', '1', '4'],
                    'correctIndex': 0,
                    'optionDiagnosticsVi': [
                        'Chính xác: Khi x → ±∞ bậc tử (1) < bậc mẫu (2) nên có 1 TCN y = 0; tại x = 2 và x = 3 tử số khác 0 nên cả hai đều là TCĐ ⇒ tổng cộng 3 đường.',
                        'Lỗi bỏ sót TCN y = 0 khi x → ±∞ hoặc loại nhầm 1 nghiệm mẫu số dù tử số không triệt tiêu tại x = 2, x = 3.',
                        'Lỗi chỉ tính tiệm cận ngang y = 0 mà quên xét 2 nghiệm của mẫu số x² - 5x + 6 = 0.',
                        'Lỗi ngỡ √(x² + 16) khi x → ±∞ tạo ra 2 tiệm cận ngang khác dấu (ở đây bậc tử nhỏ hơn bậc mẫu nên cả hai đầu ±∞ đều tiến về 0).',
                    ],
                    'solution': {
                        'coreMethodVi': 'Kiểm tra giới hạn tại ±∞ cho TCN và xét từng nghiệm mẫu xem có bị tử số triệt tiêu dạng 0/0 hay không.',
                        'stepByStepVi': [
                            'Bước 1 (Tiệm cận ngang): Tính lim(x→+∞) y = 0 và lim(x→-∞) y = 0 (vì bậc tử là 1 nhỏ hơn bậc mẫu là 2) ⇒ có 1 TCN y = 0.',
                            'Bước 2 (Nghiệm mẫu số): Giải x² - 5x + 6 = 0 ⇔ x = 2 hoặc x = 3 (đều thuộc tập xác định R).',
                            'Bước 3 (Kiểm tra khử 0/0): Tại x = 2 tử bằng √20 - 4 ≠ 0; tại x = 3 tử bằng 5 - 4 = 1 ≠ 0 ⇒ cả x = 2 và x = 3 đều là TCĐ. Tổng cộng 1 + 2 = 3 đường.',
                        ],
                        'commonMistakeVi': 'Nhầm lẫn giữa trường hợp tử bằng 0 (bị khử mất TCĐ) và tử khác 0, hoặc quên TCN y = 0.',
                        'howToFixVi': 'Luôn thay nghiệm mẫu vào tử số trước: tử ≠ 0 thì nhận ngay TCĐ; tử = 0 mới nhân liên hợp rút gọn.',
                        'keyFormulaVi': 'Bậc tử < Bậc mẫu ⇒ luôn có TCN y = 0; x = x₀ là nghiệm mẫu mà Tử(x₀) ≠ 0 ⇒ chắc chắn là TCĐ.',
                    },
                }
            return {
                'questionFormat': FORMAT_MULTIPLE_CHOICE,
                'examPart': 1,
                'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án lựa chọn',
                'contextPassageVi': '',
                'stem': (
                    'Trong không gian Oxyz, cho hình hộp ABCD.A\'B\'C\'D\' có A(1; 0; 1), B(2; 1; 2), '
                    'D(1; -1; 1) và A\'(3; 2; 0). Tọa độ đỉnh C\' của hình hộp là:'
                ),
                'options': ['(4; 2; 1)', '(6; 2; 3)', '(5; 2; 2)', '(2; 0; 1)'],
                'correctIndex': 0,
                'optionDiagnosticsVi': [
                    'Chính xác: Theo quy tắc hình hộp AC\' = AB + AD + AA\' ⇒ C\' = B + D + A\' - 2A = (4; 2; 1).',
                    'Lỗi quên trừ 2A: bạn cộng trực tiếp B + D + A\' = (6; 2; 3) mà quên trừ gốc A khi đổi từ vectơ sang điểm.',
                    'Lỗi trừ thiếu hệ số gốc A: bạn tính B + D + A\' - A = (5; 2; 2) (nhầm sang quy tắc hình bình hành phẳng).',
                    'Lỗi dừng ở mặt đáy: (2; 0; 1) là đỉnh C ở đáy ABCD, quên cộng vectơ cạnh bên AA\'.',
                ],
                'solution': {
                    'coreMethodVi': 'Sử dụng đẳng thức quy tắc hình hộp xuất phát từ 1 đỉnh chung gốc A.',
                    'stepByStepVi': [
                        'Bước 1: Viết quy tắc hình hộp: vectơ AC\' = vectơ AB + vectơ AD + vectơ AA\'.',
                        'Bước 2: Đổi sang tọa độ điểm: C\' - A = (B - A) + (D - A) + (A\' - A) ⇒ C\' = B + D + A\' - 2A.',
                        'Bước 3: Thay số: x = 2+1+3-2(1) = 4; y = 1+(-1)+2-0 = 2; z = 2+1+0-2(1) = 1 ⇒ C\'(4; 2; 1).',
                    ],
                    'commonMistakeVi': 'Nhầm công thức phẳng C = B + D - A sang hình hộp không gian nên thiếu -2A.',
                    'howToFixVi': 'Đếm tổng hệ số điểm vế phải phải bằng 1: 1(B) + 1(D) + 1(A\') - 2(A) = 1.',
                    'keyFormulaVi': 'Hình hộp ABCD.A\'B\'C\'D\': C\' = B + D + A\' - 2A.',
                },
            }

        if q_format == FORMAT_TRUE_FALSE:
            return {
                'questionFormat': FORMAT_TRUE_FALSE,
                'examPart': 2,
                'examPartLabelVi': 'PHẦN II · Trắc nghiệm Đúng / Sai (4 mệnh đề a, b, c, d)',
                'contextPassageVi': (
                    f'Tại trạm điều phối UAV giao hàng tự động năm {exam_year}, hệ trục Oxyz (đơn vị: mét, '
                    'mặt phẳng (Oxy) là mặt sân đáp) ghi nhận UAV xuất phát từ M(2; 1; 3) chuyển động thẳng đều '
                    'với vectơ vận tốc v = (1; 2; -1) (m/s).'
                ),
                'stem': 'Xét tính Đúng / Sai của 4 mệnh đề sau về quỹ đạo và khoảng cách của UAV:',
                'statements': [
                    {
                        'key': 'a',
                        'textVi': 'Sau t = 2 giây kể từ lúc ở M, UAV bay đến vị trí N(4; 5; 1).',
                        'isTrue': True,
                        'explanationVi': 'a) Đúng: r(2) = M + 2v = (2+2; 1+4; 3-2) = (4; 5; 1).',
                    },
                    {
                        'key': 'b',
                        'textVi': 'Tốc độ bay của UAV bằng 4 m/s.',
                        'isTrue': False,
                        'explanationVi': 'b) Sai: Tốc độ là chuẩn Euclid |v| = √(1² + 2² + (-1)²) = √6 ≈ 2,45 m/s (4 là lỗi cộng trị tuyệt đối!).',
                    },
                    {
                        'key': 'c',
                        'textVi': 'Tại thời điểm t = 3 giây, UAV tiếp đất trên mặt sân (Oxy).',
                        'isTrue': True,
                        'explanationVi': 'c) Đúng: Cao độ z(t) = 3 - t = 0 ⇔ t = 3 giây.',
                    },
                    {
                        'key': 'd',
                        'textVi': 'Khoảng cách từ điểm xuất phát M(2; 1; 3) đến trục cao độ Oz bằng 3 m.',
                        'isTrue': False,
                        'explanationVi': 'd) Sai: Hình chiếu M lên Oz là H(0; 0; 3) ⇒ d(M, Oz) = √(2² + 1²) = √5 m (3 m là khoảng cách tới mặt phẳng (Oxy)!).',
                    },
                ],
                'solution': {
                    'coreMethodVi': 'Viết phương trình tham số vị trí r(t) = M + t·v và phân biệt rõ hình chiếu lên trục với hình chiếu lên mặt phẳng.',
                    'stepByStepVi': [
                        'Bước 1: Lập r(t) = (2 + t; 1 + 2t; 3 - t). Thay t = 2 được (4; 5; 1) ⇒ a) Đúng; cho z(t) = 0 được t = 3 ⇒ c) Đúng.',
                        'Bước 2: Tính tốc độ |v| = √(1² + 2² + (-1)²) = √6 ≠ 4 ⇒ b) Sai.',
                        'Bước 3: Hình chiếu của M(2; 1; 3) lên Oz là H(0; 0; 3) ⇒ MH = √(2² + 1²) = √5 ≠ 3 ⇒ d) Sai.',
                    ],
                    'commonMistakeVi': 'Nhầm khoảng cách đến trục Oz (√(x² + y²)) thành khoảng cách đến mặt phẳng (Oxy) (|z|).',
                    'howToFixVi': 'Chiếu lên trục nào thì giữ nguyên tọa độ trục đó, cho 2 tọa độ còn lại bằng 0 rồi tính độ dài.',
                    'keyFormulaVi': 'd(M, Oz) = √(xM² + yM²); d(M, (Oxy)) = |zM|.',
                },
            }

        # SHORT_ANSWER Toán (<= 4 ký tự: '18' hoặc '13,8')
        return {
            'questionFormat': FORMAT_SHORT_ANSWER,
            'examPart': 3,
            'examPartLabelVi': 'PHẦN III · Trả lời ngắn (Tối đa 4 ký tự)',
            'contextPassageVi': '',
            'stem': (
                f'{tag_prefix}Trong không gian Oxyz, hai trạm cảm biến đặt tại A(1; 2; 3) và B(4; -1; 6). '
                'Cần đặt bộ thu M(a; b; 0) trên mặt sàn (Oxy) sao cho độ dài vectơ |MA + 2MB| đạt giá trị nhỏ nhất. '
                'Tính giá trị biểu thức T = a + b + |MA + 2MB|_min (làm tròn đến hàng đơn vị nếu cần).'
            ),
            'shortAnswer': {
                'canonical': '18',
                'acceptedVariants': ['18', '18,0', '18.0'],
                'maxChars': 4,
                'roundingRuleVi': 'Điền số nguyên tối đa 4 ký tự (VD: 18).',
                'numericTrapsVi': {
                    '8': 'Bạn đã quên nhân hệ số tâm tỉ cự k = 1 + 2 = 3 cho đoạn MI_min = 5 (lấy 3 + 0 + 5 = 8 thay vì 3 + 0 + 15 = 18)!',
                    '15': 'Bạn mới tính đúng |MA + 2MB|_min = 15 nhưng quên cộng a + b = 3 + 0 của điểm M(3; 0; 0)!',
                },
            },
            'solution': {
                'coreMethodVi': 'Đưa tổng vectơ có trọng số về tâm tỉ cự I để quy bài toán cực trị về hình chiếu vuông góc.',
                'stepByStepVi': [
                    'Bước 1: Tìm tâm tỉ cự I thỏa IA + 2IB = 0 ⇒ I = (A + 2B)/3 = ((1+8)/3; (2-2)/3; (3+12)/3) = (3; 0; 5).',
                    'Bước 2: Biến đổi |MA + 2MB| = |(MI + IA) + 2(MI + IB)| = |3MI| = 3·MI.',
                    'Bước 3: Do M ∈ (Oxy), MI nhỏ nhất khi M là hình chiếu vuông góc của I(3; 0; 5) lên (Oxy) ⇒ M(3; 0; 0) (a=3, b=0) và MI_min = 5 ⇒ |MA + 2MB|_min = 15 ⇒ T = 3 + 0 + 15 = 18.',
                ],
                'commonMistakeVi': 'Quên hệ số tổng trọng số |k₁ + k₂| = 3 trước độ dài đoạn MI_min.',
                'howToFixVi': 'Viết rõ hằng đẳng thức |k₁MA + k₂MB| = |k₁ + k₂|·MI ngay dòng đầu trước khi chiếu vuông góc.',
                'keyFormulaVi': 'I = (k₁A + k₂B)/(k₁ + k₂) ⇒ |k₁MA + k₂MB| = |k₁ + k₂|·MI.',
            },
        }

    # -------------------- 2. KHTN & CÔNG NGHỆ / TIN HỌC (3 PHẦN) --------------------
    if subject in {'VAT_LY', 'HOA_HOC', 'SINH_HOC', 'TIN_HOC', 'CONG_NGHE'}:
        if q_format == FORMAT_MULTIPLE_CHOICE:
            if subject == 'HOA_HOC':
                return {
                    'questionFormat': FORMAT_MULTIPLE_CHOICE,
                    'examPart': 1,
                    'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án lựa chọn',
                    'contextPassageVi': '',
                    'stem': (
                        f'{tag_prefix}Trong dây chuyền sản xuất bio-ethanol sinh học năm {exam_year}, '
                        'lên men 324 kg tinh bột với hiệu suất toàn quá trình đạt 75% thu được bao nhiêu kg C₂H₅OH?'
                    ),
                    'options': ['138 kg', '184 kg', '69 kg', '245,3 kg'],
                    'correctIndex': 0,
                    'optionDiagnosticsVi': [
                        'Chính xác: n(mắt xích) = 324/162 = 2 kmol ⇒ n(C₂H₅OH) = 2 × 2 × 0,75 = 3 kmol ⇒ m = 3 × 46 = 138 kg.',
                        'Lỗi quên nhân hiệu suất 75%: 184 kg là khối lượng lý thuyết khi H = 100%.',
                        'Lỗi thiếu hệ số 2 phân tử ethanol tạo thành từ 1 mắt xích tinh bột.',
                        'Lỗi chia cho 0,75 thay vì nhân 0,75 khi tính lượng sản phẩm thu được.',
                    ],
                    'solution': {
                        'coreMethodVi': 'Áp dụng bảo toàn mắt xích (C₆H₁₀O₅)n → 2n C₂H₅OH và quy tắc nhân hiệu suất thuận chiều.',
                        'stepByStepVi': [
                            'Bước 1: Số kmol mắt xích tinh bột = 324 / 162 = 2 kmol.',
                            'Bước 2: Số kmol C₂H₅OH thực tế = 2 × 2 × (75 / 100) = 3 kmol.',
                            'Bước 3: Khối lượng C₂H₅OH = 3 × 46 = 138 kg.',
                        ],
                        'commonMistakeVi': 'Quên hệ số 2 C₂H₅OH hoặc chia ngược hiệu suất.',
                        'howToFixVi': 'Ghi nhớ quy tắc "Phải Nhân – Trái Chia" với hiệu suất H%.',
                        'keyFormulaVi': 'C₆H₁₀O₅ (162) → 2 C₂H₅OH (2×46); m_sp = m_lý_thuyết × H%.',
                    },
                }
            if subject == 'SINH_HOC':
                return {
                    'questionFormat': FORMAT_MULTIPLE_CHOICE,
                    'examPart': 1,
                    'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án lựa chọn',
                    'contextPassageVi': '',
                    'stem': 'Một đoạn MẠCH BỔ SUNG của gen cấu trúc có trình tự 5\' - A T G X G T - 3\'. Trình tự mARN phiên mã từ gen này là:',
                    'options': ['5\' - A U G X G U - 3\'', '5\' - U A X G X A - 3\'', '3\' - A U G X G U - 5\'', '5\' - A T G X G T - 3\''],
                    'correctIndex': 0,
                    'optionDiagnosticsVi': [
                        'Chính xác: Mạch bổ sung (5\'→3\') cùng chiều với mARN (5\'→3\'), chỉ cần thay T bằng U.',
                        'Lỗi đọc nhầm mạch bổ sung thành mạch gốc 3\'→5\' nên bắt cặp bổ sung thêm 1 lần nữa!',
                        'Lỗi ngược chiều 3\'→5\' trên phân tử mARN.',
                        'Lỗi quên thay bazơ T thành U trên ARN.',
                    ],
                    'solution': {
                        'coreMethodVi': 'Kiểm tra kỹ tên mạch đề cho (mạch gốc 3\'→5\' hay mạch bổ sung 5\'→3\') trước khi viết mARN.',
                        'stepByStepVi': [
                            'Bước 1: Đề cho MẠCH BỔ SUNG 5\' - A T G X G T - 3\' ⇒ mạch gốc làm khuôn là 3\' - T A X G X A - 5\'.',
                            'Bước 2: Phiên mã từ mạch gốc 3\'→5\' theo NTBS (A-U, T-A, G-X, X-G) thu được 5\' - A U G X G U - 3\'.',
                            'Bước 3: Đối chiếu nhanh: mARN 5\'→3\' trùng trình tự mạch bổ sung 5\'→3\' khi đổi T → U.',
                        ],
                        'commonMistakeVi': 'Thấy trình tự ADN là vội bắt cặp bổ sung ngay mà không nhìn chữ "mạch bổ sung".',
                        'howToFixVi': 'Gạch chân 2 từ khóa: tên mạch (gốc hay bổ sung) và chiều (3\'→5\' hay 5\'→3\').',
                        'keyFormulaVi': 'mARN (5\'→3\') = Mạch bổ sung (5\'→3\') thay T bằng U.',
                    },
                }
            if subject == 'TIN_HOC':
                return {
                    'questionFormat': FORMAT_MULTIPLE_CHOICE,
                    'examPart': 1,
                    'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án lựa chọn',
                    'contextPassageVi': '',
                    'stem': 'Trong CSS (Tin học 12), bộ chọn nào áp dụng định dạng riêng cho phần tử duy nhất có thuộc tính id="bang-diem"?',
                    'options': ['#bang-diem', '.bang-diem', 'bang-diem', '*bang-diem'],
                    'correctIndex': 0,
                    'optionDiagnosticsVi': [
                        'Chính xác: Bộ chọn ID trong CSS bắt đầu bằng dấu thăng # (#bang-diem).',
                        'Lỗi nhầm sang bộ chọn lớp class (.bang-diem áp dụng cho class="bang-diem").',
                        'Lỗi nhầm sang bộ chọn tên thẻ HTML (element selector).',
                        'Lỗi cú pháp: dấu * là bộ chọn phổ quát (universal selector).',
                    ],
                    'solution': {
                        'coreMethodVi': 'Phân biệt 3 bộ chọn CSS cốt lõi: thẻ (tên thẻ), class (dấu chấm `.`) và id (dấu thăng `#`).',
                        'stepByStepVi': [
                            'Bước 1: Đề bài yêu cầu chọn theo thuộc tính `id="bang-diem"`.',
                            'Bước 2: Trong CSS, thuộc tính `id` ánh xạ với ký hiệu `#` đứng trước giá trị id.',
                            'Bước 3: Chọn `#bang-diem` (độ ưu tiên specificity cao hơn `.class` và tên thẻ).',
                        ],
                        'commonMistakeVi': 'Nhầm dấu chấm `.` (class) với dấu thăng `#` (id).',
                        'howToFixVi': 'Nhớ quy ước: `id` là mã định danh duy nhất (# số hiệu), `class` là nhóm lớp (.).',
                        'keyFormulaVi': 'CSS Selector: `#id` > `.class` > `tag`.',
                    },
                }
            # VAT_LY / CONG_NGHE
            return {
                'questionFormat': FORMAT_MULTIPLE_CHOICE,
                'examPart': 1,
                'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án lựa chọn',
                'contextPassageVi': '',
                'stem': (
                    'Cuộn dây phẳng N = 100 vòng, diện tích mỗi vòng S = 20 cm² đặt trong từ trường đều B '
                    'hợp với MẶT PHẲNG khung góc 30°. Khi B giảm đều từ 0,4 T về 0 trong 0,05 s thì độ lớn suất điện động cảm ứng là:'
                ),
                'options': ['0,8 V', '1,39 V', '8000 V', '1,6 V'],
                'correctIndex': 0,
                'optionDiagnosticsVi': [
                    'Chính xác: S = 2×10⁻³ m², góc pháp tuyến α = 90° - 30° = 60° ⇒ |ec| = 100 × 0,4 × 2×10⁻³ × cos60° / 0,05 = 0,8 V.',
                    'Lỗi sập bẫy góc 30°: thay trực tiếp cos30° thay vì góc hợp với pháp tuyến α = 90° - 30° = 60°!',
                    'Lỗi quên đổi 20 cm² sang 20×10⁻⁴ m².',
                    'Lỗi bỏ quên thừa số cos60° = 0,5.',
                ],
                'solution': {
                    'coreMethodVi': 'Đổi diện tích về m² và xác định góc α giữa vectơ B với vectơ PHÁP TUYẾN của mặt khung.',
                    'stepByStepVi': [
                        'Bước 1: S = 20 cm² = 2×10⁻³ m²; góc với mặt khung β = 30° ⇒ góc với pháp tuyến α = 90° - 30° = 60°.',
                        'Bước 2: Độ biến thiên từ thông |ΔΦ| = N·|ΔB|·S·cos60° = 100 × 0,4 × 2×10⁻³ × 0,5 = 0,04 Wb.',
                        'Bước 3: Suất điện động cảm ứng |ec| = |ΔΦ| / Δt = 0,04 / 0,05 = 0,8 V.',
                    ],
                    'commonMistakeVi': 'Thay thẳng góc hợp với mặt phẳng khung vào cos(α) và quên đổi cm² → m².',
                    'howToFixVi': 'Vẽ nhanh vectơ pháp tuyến n vuông góc mặt khung để thấy ngay α = 90° - β.',
                    'keyFormulaVi': '|ec| = N·|ΔB|·S·cos(90° - β) / Δt; 1 cm² = 10⁻⁴ m².',
                },
            }

        if q_format == FORMAT_TRUE_FALSE:
            return {
                'questionFormat': FORMAT_TRUE_FALSE,
                'examPart': 2,
                'examPartLabelVi': 'PHẦN II · Trắc nghiệm Đúng / Sai (4 mệnh đề a, b, c, d)',
                'contextPassageVi': (
                    f'Trong thí nghiệm kiểm định cảm biến lực từ năm {exam_year}, đoạn dây dẫn thẳng dài L = 50 cm '
                    'mang dòng điện I = 4 A đặt trong từ trường đều B = 0,2 T hợp với đường sức từ góc α = 30°.'
                ),
                'stem': 'Xét tính Đúng / Sai của 4 nhận định kỹ thuật sau:',
                'statements': [
                    {'key': 'a', 'textVi': 'Chiều dài đoạn dây quy đổi ra đơn vị SI là L = 0,5 m.', 'isTrue': True, 'explanationVi': 'a) Đúng: 50 cm = 0,5 m.'},
                    {'key': 'b', 'textVi': 'Độ lớn lực từ tác dụng lên đoạn dây bằng 0,2 N.', 'isTrue': True, 'explanationVi': 'b) Đúng: F = B·I·L·sin30° = 0,2 × 4 × 0,5 × 0,5 = 0,2 N.'},
                    {'key': 'c', 'textVi': 'Khi xoay dây song song với đường sức từ (α = 0°), lực từ đạt cực đại 0,4 N.', 'isTrue': False, 'explanationVi': 'c) Sai: α = 0° ⇒ sin0° = 0 ⇒ F = 0 N (cực đại khi α = 90°!).'},
                    {'key': 'd', 'textVi': 'Vectơ lực từ F nằm trong mặt phẳng chứa đoạn dây dẫn và vectơ cảm ứng từ B.', 'isTrue': False, 'explanationVi': 'd) Sai: Lực từ F luôn vuông góc với mặt phẳng chứa dòng điện I và vectơ B.'},
                ],
                'solution': {
                    'coreMethodVi': 'Áp dụng công thức lực Ampère F = B·I·L·sinα và quy tắc bàn tay trái trong không gian.',
                    'stepByStepVi': [
                        'Bước 1: Đổi L = 0,5 m (a Đúng) và tính F = 0,2 × 4 × 0,5 × sin30° = 0,2 N (b Đúng).',
                        'Bước 2: Khi dây song song đường sức (α = 0°), sin0° = 0 nên lực từ triệt tiêu F = 0 (c Sai).',
                        'Bước 3: Theo quy tắc bàn tay trái, chiều ngón cái choãi 90° vuông góc với mặt phẳng (I, B) (d Sai).',
                    ],
                    'commonMistakeVi': 'Nhầm hàm sinα trong lực từ F = BIL·sinα với hàm cosα trong từ thông Φ = BS·cosα.',
                    'howToFixVi': 'Nhớ: Dây song song đường sức từ thì không bị đẩy (F = 0 ⇒ phải đi với sinα).',
                    'keyFormulaVi': 'F = B·I·L·sinα; F ⊥ mp(I, B).',
                },
            }

        # SHORT_ANSWER KHTN/CN (<= 4 ký tự: '2,7')
        return {
            'questionFormat': FORMAT_SHORT_ANSWER,
            'examPart': 3,
            'examPartLabelVi': 'PHẦN III · Trả lời ngắn (Tối đa 4 ký tự)',
            'contextPassageVi': '',
            'stem': (
                f'{tag_prefix}Một bình cảm biến áp suất dung tích không đổi chứa khí lý tưởng ở 27°C có áp suất 1,8 atm. '
                'Khi nhiệt độ buồng máy tăng lên 177°C thì áp suất khí bằng bao nhiêu atm? (Làm tròn đến hàng phần mười).'
            ),
            'shortAnswer': {
                'canonical': '2,7',
                'acceptedVariants': ['2,7', '2.7'],
                'maxChars': 4,
                'roundingRuleVi': 'Làm tròn đến hàng phần mười, tối đa 4 ký tự (VD: 2,7).',
                'numericTrapsVi': {
                    '11,8': 'Bạn quên cộng 273 để đổi °C sang Kelvin (lấy 1,8 × 177 / 27 = 11,8 thay vì 1,8 × 450 / 300 = 2,7)!',
                    '11.8': 'Bạn quên cộng 273 để đổi °C sang Kelvin!',
                },
            },
            'solution': {
                'coreMethodVi': 'Chuyển đổi nhiệt độ Celsius sang thang nhiệt độ tuyệt đối Kelvin trước khi áp dụng định luật đẳng tích.',
                'stepByStepVi': [
                    'Bước 1: Đổi nhiệt độ sang Kelvin: T₁ = 27 + 273 = 300 K; T₂ = 177 + 273 = 450 K.',
                    'Bước 2: Bình kín dung tích không đổi (đẳng tích): p₂ / p₁ = T₂ / T₁.',
                    'Bước 3: Tính p₂ = 1,8 × (450 / 300) = 2,7 atm (3 ký tự, thỏa chuẩn ≤ 4 ký tự QĐ 764).',
                ],
                'commonMistakeVi': 'Lấy trực tiếp tỉ số độ Celsius 177/27 làm sai số vọt gấp 4 lần.',
                'howToFixVi': 'Ghi T(K) = t(°C) + 273 ngay cạnh dữ kiện nhiệt độ trước khi bấm máy tính.',
                'keyFormulaVi': 'V = const ⇒ p₁/T₁ = p₂/T₂ với T(K) = t(°C) + 273.',
            },
        }

    # -------------------- 3. KHXH: LỊCH SỬ, ĐỊA LÍ, GDKT&PL (CHỈ 2 PHẦN + CÓ TƯ LIỆU) --------------------
    if subject in {'LICH_SU', 'DIA_LY', 'GDKT_PL'}:
        if q_format == FORMAT_MULTIPLE_CHOICE:
            if subject == 'DIA_LY':
                return {
                    'questionFormat': FORMAT_MULTIPLE_CHOICE,
                    'examPart': 1,
                    'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án lựa chọn',
                    'contextPassageVi': '',
                    'stem': (
                        f'{tag_prefix}Giải pháp trọng tâm nhằm nâng cao giá trị gia tăng và thích ứng biến đổi khí hậu '
                        'cho sản xuất nông nghiệp vùng Đồng bằng sông Cửu Long hiện nay là:'
                    ),
                    'options': [
                        'Chuyển đổi cơ cấu cây trồng – vật nuôi gắn với chế biến sâu và nông nghiệp phát thải thấp',
                        'Mở rộng tối đa diện tích lúa ba vụ truyền thống trên toàn bộ vùng ngập lũ và ven biển',
                        'Tập trung khai thác rừng ngập mặn tự nhiên để mở rộng diện tích đất trồng cây công nghiệp',
                        'Chỉ sản xuất nông sản thô phục vụ tiêu dùng nội vùng, hạn chế liên kết chuỗi giá trị xuất khẩu',
                    ],
                    'correctIndex': 0,
                    'optionDiagnosticsVi': [
                        'Chính xác: Chuyển đổi thuận thiên (tôm – lúa, cây ăn quả – thủy sản) kết hợp chế biến sâu giúp vừa thích ứng xâm nhập mặn vừa tăng giá trị xuất khẩu.',
                        'Lỗi tư duy cũ theo sản lượng: độc canh lúa 3 vụ làm suy thoái đất và rủi ro cao khi hạn mặn.',
                        'Lỗi vi phạm phát triển bền vững: phá rừng ngập mặn làm mất lá chắn bảo vệ bờ biển và hệ sinh thái.',
                        'Lỗi ngược định hướng kinh tế nông nghiệp hàng hóa hội nhập quốc tế.',
                    ],
                    'solution': {
                        'coreMethodVi': 'Đối chiếu nguyên tắc phát triển bền vững "thuận thiên + chế biến sâu + chuỗi giá trị" của ĐBSCL.',
                        'stepByStepVi': [
                            'Bước 1: Xác định thách thức lớn nhất của ĐBSCL là xâm nhập mặn, thiếu nước ngọt mùa khô và xuất khẩu thô giá trị thấp.',
                            'Bước 2: Loại bỏ các phương án mở rộng độc canh lúa 3 vụ, phá rừng ngập mặn hoặc đóng cửa thị trường.',
                            'Bước 3: Chọn giải pháp chuyển đổi cơ cấu hợp lý gắn với công nghiệp chế biến và giảm phát thải.',
                        ],
                        'commonMistakeVi': 'Nhầm lẫn giữa tăng sản lượng thô (mở rộng diện tích) với nâng cao giá trị gia tăng (chế biến sâu, chất lượng).',
                        'howToFixVi': 'Gặp câu hỏi "nâng cao giá trị gia tăng" ở Địa lí kinh tế: ưu tiên công nghệ cao, chế biến sâu và thương hiệu.',
                        'keyFormulaVi': 'Giá trị gia tăng nông nghiệp = Khoa học công nghệ + Chế biến sâu + Thích ứng sinh thái.',
                    },
                }
            if subject == 'GDKT_PL':
                return {
                    'questionFormat': FORMAT_MULTIPLE_CHOICE,
                    'examPart': 1,
                    'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án lựa chọn',
                    'contextPassageVi': '',
                    'stem': (
                        'Doanh nghiệp X đầu tư dây chuyền xử lý nước thải đạt chuẩn quốc gia, kê khai nộp thuế điện tử đúng hạn '
                        'và đóng đầy đủ bảo hiểm xã hội cho người lao động. Doanh nghiệp X đã thực hiện tốt các hình thức trách nhiệm xã hội nào?'
                    ),
                    'options': [
                        'Trách nhiệm pháp lý và trách nhiệm kinh tế – môi trường bền vững',
                        'Chỉ thực hiện trách nhiệm nhân đạo tự nguyện, không mang tính bắt buộc',
                        'Quyền tự do tuyệt đối không chịu sự quản lý của cơ quan thuế',
                        'Trách nhiệm hình sự đối với mọi cá nhân người tiêu dùng',
                    ],
                    'correctIndex': 0,
                    'optionDiagnosticsVi': [
                        'Chính xác: Nộp thuế, đóng BHXH và xử lý nước thải đạt chuẩn vừa là nghĩa vụ pháp lý bắt buộc vừa gắn với phát triển kinh tế – môi trường bền vững.',
                        'Lỗi đánh đồng nghĩa vụ pháp luật bắt buộc (thuế, BHXH, môi trường) với từ thiện tự nguyện.',
                        'Lỗi sai kiến thức Hiến pháp: quyền tự do kinh doanh luôn đặt trong khuôn khổ pháp luật.',
                        'Lỗi dùng sai thuật ngữ trách nhiệm hình sự khi doanh nghiệp đang chấp hành đúng pháp luật.',
                    ],
                    'solution': {
                        'coreMethodVi': 'Phân tách rõ 4 khía cạnh trách nhiệm xã hội của doanh nghiệp (kinh tế, pháp lý, đạo đức, nhân văn).',
                        'stepByStepVi': [
                            'Bước 1: Phân tích hành vi: nộp thuế, đóng BHXH, xử lý nước thải đạt chuẩn là các nghĩa vụ luật định.',
                            'Bước 2: Xác định đây là trách nhiệm pháp lý gắn liền phát triển kinh tế – bảo vệ môi trường.',
                            'Bước 3: Loại các đáp án gọi đây là "tự nguyện không bắt buộc" hoặc "trách nhiệm hình sự".',
                        ],
                        'commonMistakeVi': 'Nhầm bảo vệ môi trường / đóng BHXH là hoạt động thiện nguyện tùy ý của doanh nghiệp.',
                        'howToFixVi': 'Cứ có quy chuẩn nhà nước (thuế, BHXH, chuẩn xả thải) ⇒ thuộc trách nhiệm pháp lý bắt buộc.',
                        'keyFormulaVi': 'CSR bắt buộc: Pháp lý (thuế, lao động, môi trường) + Kinh tế hiệu quả.',
                    },
                }
            # LICH_SU MCQ
            return {
                'questionFormat': FORMAT_MULTIPLE_CHOICE,
                'examPart': 1,
                'examPartLabelVi': 'PHẦN I · Trắc nghiệm 4 phương án lựa chọn',
                'contextPassageVi': '',
                'stem': (
                    'Điểm tương đồng có tính nguyên tắc giữa Hiệp định Giơ-ne-vơ năm 1954 về Đông Dương '
                    'và Hiệp định Pa-ri năm 1973 về Việt Nam là các nước tham dự đều cam kết:'
                ),
                'options': [
                    'Tôn trọng các quyền dân tộc cơ bản: độc lập, chủ quyền, thống nhất và toàn vẹn lãnh thổ của Việt Nam',
                    'Rút toàn bộ quân đội nước ngoài và quân đội cách mạng ra khỏi lãnh thổ miền Nam ngay lập tức',
                    'Thiết lập hai nhà nước riêng biệt lâu dài lấy vĩ tuyến 17 làm biên giới quốc gia vĩnh viễn',
                    'Chuyển giao toàn bộ quyền tổ chức tổng tuyển cử cho Hội đồng Bảo an Liên hợp quốc điều hành',
                ],
                'correctIndex': 0,
                'optionDiagnosticsVi': [
                    'Chính xác: Cả hai văn kiện pháp lý quốc tế đều ghi nhận các quyền dân tộc cơ bản của Việt Nam (độc lập, chủ quyền, thống nhất, toàn vẹn lãnh thổ).',
                    'Lỗi sai khác biệt cốt lõi: Hiệp định Pa-ri 1973 KHÔNG buộc lực lượng vũ trang cách mạng Việt Nam rút khỏi miền Nam (khác tập kết 1954)!',
                    'Lỗi sai bản chất lịch sử: vĩ tuyến 17 chỉ là giới tuyến quân sự tạm thời, không phải biên giới chính trị hay lãnh thổ.',
                    'Lỗi sai chủ thể thực thi tổng tuyển cử.',
                ],
                'solution': {
                    'coreMethodVi': 'So sánh điểm chung về mặt pháp lý quốc tế (quyền dân tộc cơ bản) và điểm khác biệt về bố trí lực lượng (1954 tập kết vs 1973 giữ nguyên vị trí).',
                    'stepByStepVi': [
                        'Bước 1: Nhắc lại nội dung cốt lõi điều khoản mở đầu của cả Giơ-ne-vơ 1954 và Pa-ri 1973 đều công nhận 4 quyền dân tộc cơ bản.',
                        'Bước 2: Loại B vì năm 1973 chỉ có quân Mỹ và đồng minh rút về nước, quân ta ở lại miền Nam.',
                        'Bước 3: Loại C vì giới tuyến 17 chỉ mang tính tạm thời.',
                    ],
                    'commonMistakeVi': 'Nhầm điều khoản chuyển quân tập kết hai miền năm 1954 áp sang Hiệp định Pa-ri 1973.',
                    'howToFixVi': 'Lập bảng đối chiếu 2 cột (1954 vs 1973): Điểm chung = Quyền dân tộc cơ bản; Điểm tiến bộ vượt bậc 1973 = Quân Mỹ rút, quân ta giữ nguyên thế trận ở miền Nam.',
                    'keyFormulaVi': 'Điểm chung 1954 & 1973: Pháp lý công nhận Độc lập – Chủ quyền – Thống nhất – Toàn vẹn lãnh thổ.',
                },
            }

        # TRUE_FALSE cho KHXH (BẮT BUỘC có đoạn tư liệu / bảng số liệu dẫn nhập `contextPassageVi`)
        if subject == 'DIA_LY':
            return {
                'questionFormat': FORMAT_TRUE_FALSE,
                'examPart': 2,
                'examPartLabelVi': 'PHẦN II · Trắc nghiệm Đúng / Sai có Bảng số liệu dẫn nhập',
                'contextPassageVi': (
                    'BẢNG SỐ LIỆU CƠ CẤU SẢN LƯỢNG ĐIỆN PHÁT RA CỦA VIỆT NAM THEO NGUỒN (Đơn vị: %)\n'
                    '• Năm 2015: Thủy điện 37,2% | Nhiệt điện than & khí 60,4% | Năng lượng tái tạo (gió, mặt trời) 0,4% | Nguồn khác 2,0%.\n'
                    '• Năm 2024: Thủy điện 28,5% | Nhiệt điện than & khí 55,0% | Năng lượng tái tạo (gió, mặt trời) 14,8% | Nguồn khác 1,7%.'
                ),
                'stem': 'Dựa vào bảng số liệu trên và kiến thức Địa lí ngành công nghiệp năng lượng, xét tính Đúng / Sai của 4 nhận định:',
                'statements': [
                    {'key': 'a', 'textVi': 'Tỉ trọng năng lượng tái tạo (điện gió, điện mặt trời) tăng thêm 14,4 điểm phần trăm giai đoạn 2015–2024.', 'isTrue': True, 'explanationVi': 'a) Đúng: 14,8% - 0,4% = +14,4 điểm phần trăm.'},
                    {'key': 'b', 'textVi': 'Năm 2024, sản lượng thủy điện tuyệt đối (tỉ kWh) chắc chắn giảm mạnh so với năm 2015 vì tỉ trọng giảm từ 37,2% xuống 28,5%.', 'isTrue': False, 'explanationVi': 'b) Sai: Bảng chỉ cho TỈ TRỌNG (%), tổng sản lượng điện cả nước tăng gấp nhiều lần nên tỉ trọng giảm KHÔNG đồng nghĩa sản lượng tuyệt đối giảm!'},
                    {'key': 'c', 'textVi': 'Sự gia tăng tỉ trọng năng lượng tái tạo phù hợp với định hướng chuyển dịch xanh và cam kết giảm phát thải ròng.', 'isTrue': True, 'explanationVi': 'c) Đúng: Phù hợp Quy hoạch điện VIII và mục tiêu Net-Zero.'},
                    {'key': 'd', 'textVi': 'Biểu đồ thích hợp nhất để thể hiện sự thay đổi cơ cấu nguồn điện qua 2 mốc năm 2015 và 2024 là biểu đồ đường.', 'isTrue': False, 'explanationVi': 'd) Sai: Thể hiện CƠ CẤU (%) của 2 năm riêng biệt phải dùng biểu đồ TRÒN hoặc CỘT CHỒNG 100%, không dùng biểu đồ đường!'},
                ],
                'solution': {
                    'coreMethodVi': 'Phân biệt rạch ròi giữa số tương đối (tỉ trọng %) và số tuyệt đối (sản lượng thực), đồng thời nắm quy tắc chọn biểu đồ cơ cấu.',
                    'stepByStepVi': [
                        'Bước 1: Hiệu số tỉ trọng tái tạo = 14,8 - 0,4 = 14,4 điểm % ⇒ a) Đúng.',
                        'Bước 2: Bẫy kinh điển bảng cơ cấu (%): không biết quy mô tổng từng năm thì không được kết luận giá trị tuyệt đối giảm ⇒ b) Sai.',
                        'Bước 3: Xu hướng tăng điện gió/mặt trời khớp chuyển dịch xanh ⇒ c) Đúng; cơ cấu 2 năm dùng biểu đồ tròn ⇒ d) Sai.',
                    ],
                    'commonMistakeVi': 'Thấy tỉ trọng % giảm là kết luận ngay sản lượng tuyệt đối giảm, và nhầm biểu đồ đường (tốc độ tăng trưởng) với biểu đồ tròn (cơ cấu 2–3 năm).',
                    'howToFixVi': 'Kiểm tra đơn vị bảng ngay đầu tiên: nếu đơn vị là `%` và không cho tổng quy mô, mọi mệnh đề khẳng định lượng tuyệt đối tăng/giảm đều phải bác bỏ.',
                    'keyFormulaVi': 'Bảng chỉ cho `%` (không có quy mô tổng) ⇒ KHÔNG suy ra lượng tuyệt đối; Cơ cấu ≤ 3 mốc năm ⇒ Biểu đồ Tròn.',
                },
            }

        return {
            'questionFormat': FORMAT_TRUE_FALSE,
            'examPart': 2,
            'examPartLabelVi': 'PHẦN II · Trắc nghiệm Đúng / Sai có Đoạn tư liệu dẫn nhập',
            'contextPassageVi': (
                'ĐOẠN TƯ LIỆU:\n'
                '"Đại hội đại biểu toàn quốc lần thứ VI của Đảng (tháng 12-1986) khẳng định: Đổi mới không phải là thay đổi mục tiêu '
                'chủ nghĩa xã hội mà làm cho mục tiêu ấy được thực hiện có hiệu quả bằng những quan niệm đúng đắn về chủ nghĩa xã hội, '
                'những hình thức, bước đi và biện pháp thích hợp; lấy đổi mới kinh tế làm trọng tâm, đồng thời từng bước đổi mới chính trị."'
            ),
            'stem': 'Đọc đoạn tư liệu trên và xét tính Đúng / Sai của 4 mệnh đề lịch sử sau:',
            'statements': [
                {'key': 'a', 'textVi': 'Công cuộc Đổi mới ở Việt Nam từ năm 1986 kiên định mục tiêu độc lập dân tộc gắn liền với chủ nghĩa xã hội.', 'isTrue': True, 'explanationVi': 'a) Đúng: Tư liệu khẳng định rõ "không phải là thay đổi mục tiêu chủ nghĩa xã hội".'},
                {'key': 'b', 'textVi': 'Trọng tâm xuyên suốt bước đầu của đường lối Đổi mới là ưu tiên cải tổ triệt để thể chế chính trị trước khi cải cách kinh tế.', 'isTrue': False, 'explanationVi': 'b) Sai: Tư liệu chỉ rõ "lấy đổi mới kinh tế làm trọng tâm, đồng thời từng bước đổi mới chính trị"!'},
                {'key': 'c', 'textVi': 'Đường lối Đổi mới chuyển từ cơ chế kế hoạch hóa tập trung bao cấp sang kinh tế hàng hóa nhiều thành phần vận hành theo cơ chế thị trường có sự quản lý của Nhà nước.', 'isTrue': True, 'explanationVi': 'c) Đúng: Đây là nội dung cốt lõi của đổi mới kinh tế từ Đại hội VI.'},
                {'key': 'd', 'textVi': 'Công cuộc Đổi mới năm 1986 chỉ diễn ra thuần túy do tác động áp đặt từ bên ngoài, không bắt nguồn từ nhu cầu bức thiết trong nước.', 'isTrue': False, 'explanationVi': 'd) Sai: Nguyên nhân quyết định là yêu cầu khách quan khắc phục khủng hoảng kinh tế – xã hội trong nước.'},
            ],
            'solution': {
                'coreMethodVi': 'Đối chiếu trực tiếp luận điểm trong đoạn tư liệu gốc với bản chất đường lối Đổi mới 1986.',
                'stepByStepVi': [
                    'Bước 1: Đọc câu 1 tư liệu ("không thay đổi mục tiêu CNXH") ⇒ a) Đúng.',
                    'Bước 2: Đọc vế cuối tư liệu ("lấy đổi mới kinh tế làm trọng tâm") ⇒ mệnh đề b đảo ngược thành chính trị đi trước là Sai.',
                    'Bước 3: Xác nhận nội dung kinh tế hàng hóa nhiều thành phần (c Đúng) và nguyên nhân nội tại quyết định (d Sai).',
                ],
                'commonMistakeVi': 'Nhầm lẫn mối quan hệ giữa đổi mới kinh tế (trọng tâm) với đổi mới chính trị (đồng bộ, thận trọng, từng bước).',
                'howToFixVi': 'Bám sát từ khóa trực tiếp trong đoạn tư liệu dẫn nhập trước khi mở rộng liên hệ bối cảnh.',
                'keyFormulaVi': 'Đổi mới 1986: Giữ vững mục tiêu CNXH + Trọng tâm là Đổi mới Kinh tế.',
            },
        }

    # -------------------- 4. TIẾNG ANH (CHUẨN ĐỀ MỚI QĐ 764: LEAFLET / ARRANGEMENT / READING MCQ) --------------------
    archetype_idx = variant_slot % 3
    if archetype_idx == 1:
        return {
            'questionFormat': FORMAT_MULTIPLE_CHOICE,
            'examPart': 1,
            'examPartLabelVi': 'MULTIPLE CHOICE · Dialogue & Paragraph Arrangement (Chuẩn Đề Mới)',
            'contextPassageVi': (
                'Mark the letter A, B, C, or D to indicate the best arrangement of utterances or sentences '
                'to make a cohesive text:\n'
                'a. Moreover, digital flashcards space out reviews automatically based on how well you recall each concept.\n'
                'b. Consequently, students retain complex formulas far longer without exhausting late-night cramming.\n'
                'c. Active recall has proven significantly more effective than passively re-reading textbook chapters.\n'
                'd. Instead of highlighting whole pages, learners test themselves on key questions right after class.\n'
                'e. Combined with a consistent morning study routine, this method builds lasting exam confidence.'
            ),
            'stem': 'Choose the correct logical sequence of sentences (a–e):',
            'options': [
                'c - d - a - b - e',
                'c - a - b - d - e',
                'd - c - b - a - e',
                'a - c - d - e - b',
            ],
            'correctIndex': 0,
            'optionDiagnosticsVi': [
                'Chính xác: c (câu chủ đề nêu luận điểm Active recall) → d (giải thích cụ thể "Instead of...") → a (bổ sung luận cứ "Moreover...") → b (kết quả trực tiếp "Consequently...") → e (tổng kết mở rộng).',
                'Lỗi đứt mạch liên kết: đặt "Moreover" (a) ngay sau câu chủ đề rồi "Consequently" (b) trước khi giải thích cách thực hiện (d).',
                'Lỗi thiếu câu mở đầu: câu d bắt đầu bằng "Instead of..." cần câu khái quát c đứng trước làm tiền đề đối lập với "passively re-reading".',
                'Lỗi mở đoạn bằng từ nối bổ sung "Moreover" (a) — câu có "Moreover" không bao giờ đứng đầu đoạn độc lập!',
            ],
            'solution': {
                'coreMethodVi': 'Tìm câu chủ đề (Topic Sentence không chứa từ nối phụ thuộc), sau đó khóa chặt cặp liên từ chuyển ý (Instead of → Moreover → Consequently).',
                'stepByStepVi': [
                    'Bước 1: Loại D vì câu a bắt đầu bằng "Moreover"; so c và d thì c giới thiệu khái niệm "Active recall vs passively re-reading" ⇒ c đứng đầu.',
                    'Bước 2: Câu d ("Instead of highlighting...") triển khai trực tiếp ý "passively re-reading" ở cuối câu c ⇒ cặp c - d.',
                    'Bước 3: a ("Moreover...") bổ sung công cụ flashcards, dẫn tới hệ quả b ("Consequently...") và câu kết e ⇒ c - d - a - b - e.',
                ],
                'commonMistakeVi': 'Dịch lướt nghĩa từng câu rời rạc mà bỏ qua dấu hiệu liên kết hình thức (Discourse markers: Instead of, Moreover, Consequently).',
                'howToFixVi': 'Khoanh tròn từ đầu tiên của cả 5 câu a–e trước: câu không có liên từ nối tiếp làm câu mở đầu, "Moreover/Furthermore" đi giữa, "Consequently/Therefore" đi gần cuối.',
                'keyFormulaVi': 'Arrangement Flow: Topic Sentence → Contrast/Detail (Instead of) → Addition (Moreover) → Result (Consequently).',
            },
        }

    return {
        'questionFormat': FORMAT_MULTIPLE_CHOICE,
        'examPart': 1,
        'examPartLabelVi': 'MULTIPLE CHOICE · Green Campus Leaflet Cloze (Chuẩn Đề Mới)',
        'contextPassageVi': (
            f'GREEN CAMPUS INITIATIVE {exam_year} — SMALL HABITS, LASTING IMPACT!\n'
            'Every week, thousands of single-use plastic cups are thrown away after morning classes. '
            'Join our student-led campaign to (1) ____ unnecessary plastic waste! '
            'Students bringing reusable bottles to the campus cafe will receive a 15% discount, '
            '____ (2) encourages everyone to build sustainable daily routines.'
        ),
        'stem': 'Choose the option that best fits BOTH blanks (1) and (2) in the leaflet above:',
        'options': [
            '(1) cut down on  |  (2) which',
            '(1) put up with  |  (2) that',
            '(1) look forward to  |  (2) who',
            '(1) run out of  |  (2) what',
        ],
        'correctIndex': 0,
        'optionDiagnosticsVi': [
            'Chính xác: (1) "cut down on" = cắt giảm lượng rác thải nhựa; (2) sau dấu phẩy thay thế cho cả mệnh đề phía trước bắt buộc dùng đại từ quan hệ "which".',
            'Lỗi đôi: "put up with" nghĩa là chịu đựng (sai nghĩa tờ rơi), và sau dấu phẩy mệnh đề quan hệ không xác định TUYỆT ĐỐI KHÔNG dùng "that"!',
            'Lỗi nghĩa & đại từ: "look forward to" = mong đợi; "who" chỉ người không thay thế cho sự việc phía trước.',
            'Lỗi ngữ pháp: "what" không phải đại từ quan hệ nối tiếp sau dấu phẩy.',
        ],
        'solution': {
            'coreMethodVi': 'Kết hợp nghĩa cụm động từ chủ đề Môi trường (Green Living) với quy tắc mệnh đề quan hệ nối tiếp sau dấu phẩy.',
            'stepByStepVi': [
                'Bước 1: Chỗ trống (1) đi với tân ngữ "unnecessary plastic waste" trong chiến dịch sống xanh ⇒ cần phrasal verb mang nghĩa cắt giảm: "cut down on".',
                'Bước 2: Chỗ trống (2) đứng ngay sau dấu phẩy (`, ____ encourages...`), bổ sung ý cho toàn bộ mệnh đề trước đó.',
                'Bước 3: Chỉ có "which" mới thay thế được cho cả mệnh đề đứng trước sau dấu phẩy (loại "that", "who", "what").',
            ],
            'commonMistakeVi': 'Quên quy tắc cấm dùng "that" sau dấu phẩy và nhầm "what" với "which" khi thay cho cả câu.',
            'howToFixVi': 'Thấy cấu trúc `[Mệnh đề hoàn chỉnh], ____ + V_số_ít`: chọn ngay `which`!',
            'keyFormulaVi': 'cut down on sth = reduce sth; `Clause, which + V(singular)` = điều đó giúp...',
        },
    }


def validate_qd764_question_payload(
    item: dict[str, Any],
    *,
    subject_spec: dict[str, Any],
) -> tuple[bool, str]:
    """Kiểm định chặt chẽ cấu trúc câu hỏi trước khi lưu vào `generated_questions`."""
    q_fmt = str(item.get('questionFormat') or '').strip().upper()
    if q_fmt not in subject_spec['allowedFormats']:
        return False, f'Format {q_fmt} không thuộc chuẩn QĐ 764 của môn {subject_spec["subject"]}'

    stem = str(item.get('stem') or '').strip()
    if len(stem) < 12:
        return False, 'Stem câu hỏi quá ngắn'

    if q_fmt == FORMAT_MULTIPLE_CHOICE:
        opts = item.get('options')
        if not isinstance(opts, list) or len(opts) != 4 or any(not str(x).strip() for x in opts):
            return False, 'MULTIPLE_CHOICE phải có đúng 4 phương án khác rỗng'
        c_idx = item.get('correctIndex')
        if not isinstance(c_idx, int) or not (0 <= c_idx <= 3):
            return False, 'correctIndex phải thuộc 0..3'

    elif q_fmt == FORMAT_TRUE_FALSE:
        stmts = item.get('statements')
        if not isinstance(stmts, list) or len(stmts) != 4:
            return False, 'TRUE_FALSE phải có đúng 4 mệnh đề a, b, c, d'
        if subject_spec.get('requiresSourcePassageForTF') and len(str(item.get('contextPassageVi') or '').strip()) < 25:
            return False, 'Môn KHXH bắt buộc có đoạn tư liệu/bảng số liệu dẫn nhập ở phần TRUE_FALSE'

    elif q_fmt == FORMAT_SHORT_ANSWER:
        sa = item.get('shortAnswer')
        if not isinstance(sa, dict):
            return False, 'Thiếu cấu hình shortAnswer'
        ok_sa, norm_val = validate_qd764_short_answer(str(sa.get('canonical') or ''))
        if not ok_sa:
            return False, f'Đáp án SHORT_ANSWER "{norm_val}" vượt quá 4 ký tự hoặc sai quy chuẩn QĐ 764'
        sa['canonical'] = norm_val
        if not str(sa.get('roundingRuleVi') or '').strip():
            return False, 'SHORT_ANSWER bắt buộc có quy tắc làm tròn roundingRuleVi'

    sol = item.get('solution')
    if not isinstance(sol, dict) or not isinstance(sol.get('stepByStepVi'), list) or len(sol['stepByStepVi']) < 2:
        return False, 'Thiếu lời giải từng bước (solution.stepByStepVi)'

    return True, 'OK'


def _call_gemini_for_qd764_question(
    settings: Settings,
    *,
    subject_spec: dict[str, Any],
    pacing_info: dict[str, Any],
    q_format: str,
    reference_templates: list[dict[str, Any]],
    negative_examples: list[dict[str, Any]],
) -> dict[str, Any] | None:
    if settings.gemini_mock_mode or not settings.has_gemini_key:
        return None

    ref_lines = [
        f'- Khái niệm: {t.get("conceptSummaryVi", "")} | Khung cấu trúc: {t.get("structuralSkeletonVi", "")}'
        for t in reference_templates[:3]
    ]
    ref_block = '\n'.join(ref_lines) if ref_lines else '- Bám sát chuẩn kiến thức kỹ năng GDPT 2018.'
    neg_block = build_negative_examples_prompt_block(negative_examples)

    prompt = (
        f'Bạn là chuyên gia biên soạn đề thi Tốt nghiệp THPT năm {pacing_info["examYear"]} theo đúng QĐ 764/QĐ-BGDĐT.\n'
        f'- Môn: {subject_spec["subjectLabelVi"]} ({subject_spec["subject"]}) · Khối {pacing_info["grade"]}\n'
        f'- Chuyên đề: {pacing_info["topicTitleVi"]}\n'
        f'- Trạng thái tiến độ: {pacing_info["pacingState"]} → Mức độ bắt buộc: {pacing_info["difficultyLabelVi"]}\n'
        f'- Bối cảnh thực tế năm {pacing_info["examYear"]} gợi ý lồng ghép: {pacing_info["realWorldContextVi"]}\n'
        f'- Định dạng câu hỏi cần tạo: {q_format}\n'
        f'- Khuôn mẫu kiến thức tham khảo (TUYỆT ĐỐI KHÔNG chép nguyên văn câu cũ):\n{ref_block}\n'
        f'{neg_block}\n\n'
        'Yêu cầu bắt buộc:\n'
        '1. Nếu là SHORT_ANSWER: đáp số `shortAnswer.canonical` TỐI ĐA 4 KÝ TỰ (chỉ gồm chữ số, dấu `-`, dấu phẩy `,`), kèm `roundingRuleVi` rõ ràng.\n'
        '2. Nếu là TRUE_FALSE cho Lịch sử/Địa lí/GDKT&PL: bắt buộc có `contextPassageVi` (đoạn tư liệu hoặc bảng số liệu dẫn nhập dài >= 40 từ).\n'
        '3. Nếu là TIENG_ANH: chỉ sinh MULTIPLE_CHOICE dạng thông báo/tờ rơi điền khuyết, sắp xếp hội thoại/đoạn văn a-b-c-d-e hoặc đọc hiểu trong `contextPassageVi`.\n'
        '4. Phải có `solution` đầy đủ (`coreMethodVi`, `stepByStepVi` gồm 3 bước rõ ràng, `commonMistakeVi`, `howToFixVi`, `keyFormulaVi`) để học sinh xem chữa đề sau khi nộp.\n'
        'Trả về duy nhất 1 JSON object khớp đúng schema: '
        '{"questionFormat": "...", "contextPassageVi": "...", "stem": "...", '
        '"options": ["...","...","...","..."], "correctIndex": 0, '
        '"optionDiagnosticsVi": ["...","...","...","..."], '
        '"statements": [{"key":"a","textVi":"...","isTrue":true,"explanationVi":"..."}], '
        '"shortAnswer": {"canonical":"...", "acceptedVariants":["..."], "roundingRuleVi":"...", "numericTrapsVi":{}}, '
        '"solution": {"coreMethodVi":"...", "stepByStepVi":["Bước 1: ...","Bước 2: ...","Bước 3: ..."], '
        '"commonMistakeVi":"...", "howToFixVi":"...", "keyFormulaVi":"..."}}'
    )

    model_name = settings.gemini_primary_model or 'gemini-3.5-flash'
    url = f'{settings.gemini_api_base_url.rstrip("/")}/v1beta/models/{model_name}:generateContent'
    payload: dict[str, Any] = {
        'contents': [{'role': 'user', 'parts': [{'text': prompt}]}],
        'generationConfig': {
            'temperature': 0.35,
            'maxOutputTokens': 2000,
            'responseMimeType': 'application/json',
        },
    }
    if model_name.startswith('gemini-3'):
        payload['generationConfig']['thinkingConfig'] = {'thinkingLevel': 'low'}

    try:
        with httpx.Client(timeout=settings.gemini_timeout_seconds) as client:
            resp = client.post(
                url,
                headers={
                    'x-goog-api-key': settings.get_gemini_secret(),
                    'Content-Type': 'application/json',
                },
                json=payload,
            )
            if resp.status_code >= 400:
                return None
            parsed = _parse_json_object(_extract_candidate_text(resp.json()))
            if not parsed:
                return None
            ok, _reason = validate_qd764_question_payload(parsed, subject_spec=subject_spec)
            return parsed if ok else None
    except Exception as exc:
        logger.warning('Live Gemini question generation fallback triggered: %s', exc)
        return None


def build_generation_prompt_preview(
    store: FirestoreBankStore,
    *,
    subject: str,
    grade: str,
    topic: str | None = None,
) -> dict[str, Any]:
    """Hàm hỗ trợ kiểm định & audit prompt: trả về danh sách `negative_examples` (`ARCHIVED_EASY`),
    `reference_templates` (`vnhsge_templates`) và mức độ khó phân hóa theo tiến độ."""
    pacing = resolve_topic_pacing_and_difficulty(
        store, subject=subject, grade=grade, topic=topic
    )
    neg = get_recent_archived_easy_examples(
        store,
        subject=pacing['subject'],
        grade=pacing['grade'],
        topic=pacing['topic'],
        limit=2,
    )
    refs = store.query_documents(
        'vnhsge_templates',
        subject=pacing['subject'],
        grade=pacing['grade'],
        limit=3,
    )
    return {
        'pacing': pacing,
        'negativeExamplesCount': len(neg),
        'negativeExamplesPromptBlock': build_negative_examples_prompt_block(neg),
        'referenceTemplateIds': [str(r.get('templateId') or '') for r in refs],
    }


def generate_exam_or_practice_set(
    store: FirestoreBankStore,
    *,
    subject: str,
    grade: str = 'Lớp 12',
    topic: str | None = None,
    force_review_studied: bool = False,
    prefer_live_gemini: bool = False,
    settings: Settings | None = None,
    ref_date: date | None = None,
) -> dict[str, Any]:
    """Sinh trọn bộ câu hỏi chuẩn cấu trúc QĐ 764/QĐ-BGDĐT theo đúng nhóm môn:
    - Toán / Lý / Hóa / Sinh / Tin / Công nghệ: 3 câu đại diện đủ 3 Phần (`MULTIPLE_CHOICE`, `TRUE_FALSE`, `SHORT_ANSWER`).
    - Sử / Địa / GDKT&PL: 2 câu đại diện đúng 2 Phần (`MULTIPLE_CHOICE`, `TRUE_FALSE` kèm tư liệu/bảng số liệu).
    - Tiếng Anh: 2 câu `MULTIPLE_CHOICE` chuẩn đề mới (`Leaflet Cloze` & `Dialogue/Paragraph Arrangement`).
    Lưu toàn bộ câu mới vào `generated_questions` với `examYear`, `attemptCount=0`, `correctCount=0`, `status="ACTIVE"`.
    """
    cfg = settings or get_settings()
    subj_spec = get_qd764_subject_spec(subject)
    pacing = resolve_topic_pacing_and_difficulty(
        store,
        subject=subj_spec['subject'],
        grade=grade,
        topic=topic,
        force_review_studied=force_review_studied,
        ref_date=ref_date,
    )

    refs = store.query_documents(
        'vnhsge_templates',
        subject=pacing['subject'],
        grade=pacing['grade'],
        topic=pacing['topic'],
        limit=3,
    )
    if not refs:
        refs = store.query_documents(
            'vnhsge_templates',
            subject=pacing['subject'],
            limit=3,
        )

    neg_examples = get_recent_archived_easy_examples(
        store,
        subject=pacing['subject'],
        grade=pacing['grade'],
        topic=pacing['topic'],
        limit=2,
    )

    allowed_formats: list[str] = list(subj_spec['allowedFormats'])
    target_slots: list[str] = (
        [FORMAT_MULTIPLE_CHOICE, FORMAT_MULTIPLE_CHOICE]
        if allowed_formats == [FORMAT_MULTIPLE_CHOICE]
        else allowed_formats
    )

    generated_items: list[dict[str, Any]] = []
    for slot_idx, q_fmt in enumerate(target_slots):
        raw_item: dict[str, Any] | None = None
        if prefer_live_gemini:
            raw_item = _call_gemini_for_qd764_question(
                cfg,
                subject_spec=subj_spec,
                pacing_info=pacing,
                q_format=q_fmt,
                reference_templates=refs,
                negative_examples=neg_examples,
            )

        if raw_item is None:
            raw_item = _build_verified_qd764_fallback_item(
                subject=pacing['subject'],
                grade=pacing['grade'],
                topic=pacing['topic'],
                topic_title_vi=pacing['topicTitleVi'],
                q_format=q_fmt,
                pacing_state=pacing['pacingState'],
                score_band=pacing['targetScoreBand'],
                exam_year=pacing['examYear'],
                real_context_vi=pacing['realWorldContextVi'],
                variant_slot=slot_idx,
            )

        ok, reason = validate_qd764_question_payload(raw_item, subject_spec=subj_spec)
        if not ok:
            raise ValueError(f'QĐ 764 validation error ({subj_spec["subject"]}/{q_fmt}): {reason}')

        stem_hash = hashlib.sha256(
            f'{pacing["examYear"]}::{pacing["subject"]}::{pacing["grade"]}::{pacing["pacingState"]}::{q_fmt}::{raw_item["stem"]}'.encode(
                'utf-8'
            )
        ).hexdigest()[:12]
        qid = f'gq_{pacing["examYear"]}_{pacing["subject"].lower()}_{q_fmt.lower()[:4]}_{stem_hash}'

        existing = store.get_document('generated_questions', qid)
        if existing is not None and str(existing.get('status')) == STATUS_ACTIVE:
            full_doc = existing
        else:
            if existing is not None:
                # Nếu câu trùng hash đã bị ARCHIVED_EASY, cấp ID phiên mới gắn hậu tố tránh ghi đè lịch sử
                qid = f'{qid}_{uuid.uuid4().hex[:6]}'
            base_doc: dict[str, Any] = {
                'questionId': qid,
                'subject': pacing['subject'],
                'subjectLabelVi': subj_spec['subjectLabelVi'],
                'groupCode': subj_spec['groupCode'],
                'grade': pacing['grade'],
                'topic': pacing['topic'],
                'topicTitleVi': pacing['topicTitleVi'],
                'pacingState': pacing['pacingState'],
                'targetScoreBand': pacing['targetScoreBand'],
                'difficultyLabelVi': pacing['difficultyLabelVi'],
                'examPart': int(raw_item.get('examPart') or (slot_idx + 1)),
                'examPartLabelVi': str(
                    raw_item.get('examPartLabelVi') or f'PHẦN {slot_idx + 1} · {q_fmt}'
                ),
                'questionFormat': q_fmt,
                'contextPassageVi': str(raw_item.get('contextPassageVi') or '').strip(),
                'stem': str(raw_item['stem']).strip(),
                'options': list(raw_item.get('options') or []),
                'correctIndex': int(raw_item.get('correctIndex', 0) or 0),
                'optionDiagnosticsVi': list(raw_item.get('optionDiagnosticsVi') or []),
                'statements': list(raw_item.get('statements') or []),
                'shortAnswer': dict(raw_item.get('shortAnswer') or {}),
                'solution': dict(raw_item.get('solution') or {}),
                'referenceTemplateIds': [str(r.get('templateId') or '') for r in refs],
                'negativeExampleIdsUsed': [
                    str(n.get('questionId') or '') for n in neg_examples
                ],
                'negativeExamplesPromptUsed': build_negative_examples_prompt_block(
                    neg_examples
                ),
            }
            full_doc = ensure_generated_question_metadata(
                base_doc, exam_year=pacing['examYear']
            )
            store.set_document('generated_questions', qid, full_doc, merge=True)

        generated_items.append(full_doc)

    return {
        'examYear': pacing['examYear'],
        'schoolWeek': pacing['schoolWeek'],
        'subject': pacing['subject'],
        'subjectLabelVi': subj_spec['subjectLabelVi'],
        'groupCode': subj_spec['groupCode'],
        'allowedFormats': allowed_formats,
        'grade': pacing['grade'],
        'topic': pacing['topic'],
        'topicTitleVi': pacing['topicTitleVi'],
        'pacingState': pacing['pacingState'],
        'targetScoreBand': pacing['targetScoreBand'],
        'difficultyLabelVi': pacing['difficultyLabelVi'],
        'realWorldContextVi': pacing['realWorldContextVi'],
        'negativeExamplesInjectedCount': len(neg_examples),
        'questions': generated_items,
    }


def grade_and_explain_submission(
    store: FirestoreBankStore,
    *,
    question_doc: dict[str, Any],
    chosen_option_index: int | None = None,
    true_false_choices: list[bool] | None = None,
    short_answer_text: str | None = None,
) -> dict[str, Any]:
    """Chấm điểm bài làm của học sinh, cập nhật `quality_feedback_loop` (`attemptCount` / `correctCount` / `ARCHIVED_EASY`),
    và xuất **Bản Chữa Đề Chi Tiết (Điểm sai ở đâu · Sửa cách làm thế nào · Lời giải từng bước)**."""
    qid = str(question_doc.get('questionId') or '').strip()
    q_fmt = str(question_doc.get('questionFormat') or FORMAT_MULTIPLE_CHOICE).upper()
    sol: dict[str, Any] = dict(question_doc.get('solution') or {})
    steps_vi: list[str] = [str(s) for s in (sol.get('stepByStepVi') or [])]
    core_method_vi = str(sol.get('coreMethodVi') or '').strip()
    how_to_fix_vi = str(sol.get('howToFixVi') or '').strip()
    key_formula_vi = str(sol.get('keyFormulaVi') or '').strip()

    is_correct = False
    earned_points = 0.0
    max_points = 0.25
    student_display = ''
    correct_display = ''
    where_went_wrong_vi = ''
    statement_reviews: list[dict[str, Any]] = []

    if q_fmt == FORMAT_MULTIPLE_CHOICE:
        opts = [str(x) for x in (question_doc.get('options') or [])]
        diags = [str(x) for x in (question_doc.get('optionDiagnosticsVi') or [])]
        c_idx = int(question_doc.get('correctIndex', 0) or 0)
        letters = ['A', 'B', 'C', 'D']
        correct_display = f'{letters[c_idx]}. {opts[c_idx]}' if c_idx < len(opts) else ''
        if chosen_option_index is not None and 0 <= chosen_option_index < len(opts):
            student_display = f'{letters[chosen_option_index]}. {opts[chosen_option_index]}'
            is_correct = chosen_option_index == c_idx
            earned_points = 0.25 if is_correct else 0.0
            where_went_wrong_vi = (
                diags[chosen_option_index]
                if chosen_option_index < len(diags)
                else str(sol.get('commonMistakeVi') or 'Đối chiếu lại điều kiện đề bài.')
            )
        else:
            student_display = '(Chưa chọn phương án)'
            where_went_wrong_vi = str(sol.get('commonMistakeVi') or 'Bạn chưa chọn phương án trả lời.')

    elif q_fmt == FORMAT_TRUE_FALSE:
        max_points = 1.0
        stmts = list(question_doc.get('statements') or [])
        user_tf = list(true_false_choices or [])
        matched = 0
        wrong_bullets: list[str] = []
        s_parts: list[str] = []
        c_parts: list[str] = []

        for idx, s_obj in enumerate(stmts):
            key = str(s_obj.get('key') or ['a', 'b', 'c', 'd'][idx])
            truth = bool(s_obj.get('isTrue'))
            picked = bool(user_tf[idx]) if idx < len(user_tf) else (not truth)
            ok_i = (idx < len(user_tf)) and (picked == truth)
            if ok_i:
                matched += 1
            else:
                wrong_bullets.append(str(s_obj.get('explanationVi') or f'Mệnh đề {key}) chọn ngược.'))
            s_parts.append(f'{key}) {"Đúng" if picked else "Sai"}' if idx < len(user_tf) else f'{key}) trống')
            c_parts.append(f'{key}) {"Đúng" if truth else "Sai"}')
            statement_reviews.append(
                {
                    'key': key,
                    'textVi': str(s_obj.get('textVi') or ''),
                    'studentChoice': picked if idx < len(user_tf) else None,
                    'correctChoice': truth,
                    'isCorrect': ok_i,
                    'explanationVi': str(s_obj.get('explanationVi') or ''),
                }
            )

        earned_points = {4: 1.0, 3: 0.5, 2: 0.25, 1: 0.1}.get(matched, 0.0)
        is_correct = matched == len(stmts) and len(stmts) == 4
        student_display = ' · '.join(s_parts)
        correct_display = ' · '.join(c_parts)
        where_went_wrong_vi = (
            'Phân tích chính xác cả 4/4 mệnh đề (trọn 1,00 điểm chuẩn Bộ GD&ĐT).'
            if is_correct
            else f'Đúng {matched}/4 mệnh đề ({earned_points:.2f}đ). Điểm sai cụ thể: ' + ' | '.join(wrong_bullets)
        )

    elif q_fmt == FORMAT_SHORT_ANSWER:
        max_points = 0.5 if str(question_doc.get('subject')) == 'TOAN' else 0.25
        sa_cfg = dict(question_doc.get('shortAnswer') or {})
        canonical = str(sa_cfg.get('canonical') or '')
        correct_display = canonical
        raw_ans = str(short_answer_text or '').strip()
        student_display = raw_ans or '(Bỏ trống)'
        norm_user = normalize_qd764_short_answer_text(raw_ans)
        norm_targets = {
            normalize_qd764_short_answer_text(canonical),
            *(normalize_qd764_short_answer_text(str(v)) for v in (sa_cfg.get('acceptedVariants') or [])),
        }
        is_correct = bool(norm_user) and norm_user in norm_targets
        earned_points = max_points if is_correct else 0.0
        traps: dict[str, Any] = dict(sa_cfg.get('numericTrapsVi') or {})
        if is_correct:
            where_went_wrong_vi = f'Đáp số {canonical} chính xác tuyệt đối và đúng chuẩn ≤ 4 ký tự QĐ 764.'
        elif raw_ans in traps:
            where_went_wrong_vi = str(traps[raw_ans])
        elif norm_user in traps:
            where_went_wrong_vi = str(traps[norm_user])
        elif len(norm_user) > 4:
            where_went_wrong_vi = (
                f'Đáp số "{raw_ans}" dài quá 4 ký tự! Hãy kiểm tra quy tắc làm tròn: '
                f'{sa_cfg.get("roundingRuleVi", "")}'
            )
        else:
            where_went_wrong_vi = str(
                sol.get('commonMistakeVi')
                or f'Kết quả "{raw_ans}" lệch ở bước biến đổi trung gian hoặc quy tắc làm tròn ({sa_cfg.get("roundingRuleVi", "")}).'
            )

    updated_q = record_question_attempt(store, question_id=qid, is_correct=is_correct) if qid else None

    return {
        'questionId': qid,
        'questionFormat': q_fmt,
        'isCorrect': is_correct,
        'earnedPoints': earned_points,
        'maxPoints': max_points,
        'studentAnswerVi': student_display,
        'correctAnswerVi': correct_display,
        'whereWentWrongVi': where_went_wrong_vi,
        'coreMethodVi': core_method_vi,
        'stepByStepSolutionVi': steps_vi,
        'howToFixApproachVi': how_to_fix_vi,
        'keyFormulaVi': key_formula_vi,
        'statementReviews': statement_reviews,
        'questionStatsAfterAttempt': (
            {
                'attemptCount': updated_q.get('attemptCount'),
                'correctCount': updated_q.get('correctCount'),
                'accuracyRate': updated_q.get('accuracyRate'),
                'status': updated_q.get('status'),
            }
            if updated_q
            else None
        ),
    }
