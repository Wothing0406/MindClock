"""Upload De cuong / Ma tran voi cong kiem 4 lop chong bypass, kho Ca nhan/Nhom & Forecast (T185).

Nguyen tac bat bien:
1. Khoa `grade_level` + `subject_code` (12 mon GDPT 2018, tach rieng CONG_NGHE_CN & CONG_NGHE_NN)
   truoc khi boc tach.
2. Tu choi thang tai lieu lech mon (`MATRIX_SUBJECT_MISMATCH`) hoac ngoai le/rac (`MATRIX_OUT_OF_SCOPE`),
   tuyet doi khong bia chu de gia.
3. Co lap moi van ban upload trong `<untrusted_upload>` de chong prompt injection.
4. Bat buoc hoc sinh tick xac nhan truoc khi kich hoat (`active`) hoac gui cho nhom cung to hop.
5. `archive_and_clean` xoa tai lieu nguon tho nhung giu nguyen lich su diem & loi sai.
"""

from __future__ import annotations

from datetime import datetime, timezone
import io
import re
from typing import Any
import xml.etree.ElementTree as ET
import zipfile

from sqlalchemy import desc, select
from sqlalchemy.orm import Session

from app.db.models import (
    CommitmentGroup,
    CommitmentGroupMember,
    ExamMatrix,
    ExamMatrixCell,
    User,
)
from app.services.ai_system_prompts import subject_display_vi
from app.services.curriculum_catalog_service import get_subject_chapters, normalize_grade_key
from app.services.eduskills_adapter import normalize_subject_code

MAX_UPLOAD_BYTES = 5 * 1024 * 1024
MAX_EXTRACTED_CHARS = 25_000

ALLOWED_UPLOAD_MIME_PREFIXES = (
    'text/',
    'application/pdf',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/msword',
    'application/octet-stream',
)

# Tu dien nhan dien dac trung 12 mon THPT (GDPT 2018) de chan upload lech mon / ngoai le.
SUBJECT_SIGNATURE_KEYWORDS: dict[str, tuple[str, ...]] = {
    'TOAN': (
        'đạo hàm', 'cực trị', 'tiệm cận', 'tích phân', 'nguyên hàm', 'vectơ', 'oxyz',
        'xác suất', 'bayes', 'logarit', 'hàm số', 'phương trình', 'hình chóp', 'lăng trụ',
        'mặt phẳng', 'đường thẳng', 'cấp số', 'giới hạn', 'lượng giác', 'khảo sát',
    ),
    'VAT_LY': (
        'từ trường', 'từ thông', 'cảm ứng điện từ', 'faraday', 'nhiệt động', 'khí lí tưởng',
        'áp suất', 'mol khí', 'phóng xạ', 'hạt nhân', 'dao động', 'sóng cơ', 'giao thoa',
        'suất điện động', 'điện trở', 'cường độ dòng điện', 'định luật ôm', 'kelvin',
    ),
    'HOA_HOC': (
        'este', 'lipid', 'xà phòng hóa', 'carbohydrate', 'glucose', 'polymer', 'amino acid',
        'peptid', 'protein', 'điện phân', 'pin điện', 'ăn mòn kim loại', 'cân bằng hóa học',
        'phản ứng', 'dung dịch', 'nồng độ', 'oxi hóa', 'axit', 'bazơ', 'mol', 'este hóa',
    ),
    'SINH_HOC': (
        'di truyền', 'dna', 'mrna', 'phiên mã', 'dịch mã', 'nhiễm sắc thể', 'đột biến',
        'operon', 'menđen', 'hardy-weinberg', 'tiến hóa', 'hệ sinh thái', 'quần thể',
        'quần xã', 'quang hợp', 'hô hấp', 'enzyme', 'nguyên phân', 'giảm phân', 'tế bào',
    ),
    'NGU_VAN': (
        'đọc hiểu', 'nghị luận xã hội', 'nghị luận văn học', 'biện pháp tu từ', 'ẩn dụ',
        'hoán dụ', 'nhân hóa', 'thơ', 'truyện ngắn', 'tác phẩm', 'tác giả', 'nhân vật',
        'thể loại', 'đoạn văn 200 chữ', 'lập luận', 'phương thức biểu đạt', 'văn bản',
    ),
    'TIENG_ANH': (
        'reading comprehension', 'cloze test', 'grammar', 'vocabulary', 'collocation',
        'phrasal verb', 'passive voice', 'conditional', 'reported speech', 'tenses',
        'arrangement', 'leaflet', 'announcement', 'synonym', 'antonym', 'paragraph',
    ),
    'LICH_SU': (
        'cách mạng', 'kháng chiến', 'hiệp định', 'điện biên phủ', 'asean', 'liên hợp quốc',
        'trật tự thế giới', 'chiến tranh lạnh', 'đổi mới', 'đối ngoại', 'việt nam 1945',
        'hội nghị', 'biên niên', 'lịch sử', 'tổng khởi nghĩa', 'thắng lợi', 'độc lập',
    ),
    'DIA_LY': (
        'khí hậu', 'gió mùa', 'đồng bằng', 'tự nhiên', 'dân cư', 'đô thị hóa', 'cơ cấu ngành',
        'kinh tế vùng', 'đông nam bộ', 'tây nguyên', 'bắc trung bộ', 'chuyển dịch cơ cấu',
        'biểu đồ', 'atlat', 'du lịch', 'xuất nhập khẩu', 'biên giới', 'địa lí',
    ),
    'GDKT_PL': (
        'tăng trưởng kinh tế', 'lạm phát', 'thất nghiệp', 'ngân sách', 'thuế', 'tín dụng',
        'bảo hiểm', 'hiến pháp', 'quyền công dân', 'nghĩa vụ công dân', 'doanh nghiệp',
        'hợp đồng lao động', 'pháp luật', 'cạnh tranh', 'cung cầu', 'hội nhập kinh tế',
    ),
    'TIN_HOC': (
        'thuật toán', 'sắp xếp', 'tìm kiếm nhị phân', 'cơ sở dữ liệu', 'sql', 'khóa chính',
        'khóa ngoại', 'mạng máy tính', 'ip', 'dns', 'html', 'css', 'python', 'cấu trúc dữ liệu',
        'bảo mật', 'giao thức', 'an toàn thông tin', 'truy vấn', 'vòng lặp',
    ),
    'CONG_NGHE_CN': (
        '3 pha', 'ba pha', 'nối sao', 'tam giác', 'máy biến áp', 'điện áp dây', 'điện áp pha',
        'cơ khí', 'gia công', 'tiện', 'phay', 'bản vẽ kỹ thuật', 'hình chiếu', 'cổng logic',
        'linh kiện điện tử', 'vi điều khiển', 'động cơ không đồng bộ', 'công suất tác dụng',
        'mạch điện tử', 'transistor', 'diode', 'tự động hóa',
    ),
    'CONG_NGHE_NN': (
        'đất trồng', 'độ chua', 'ph đất', 'phân bón', 'npk', 'vôi nông nghiệp', 'trồng trọt',
        'giống cây', 'dịch hại', 'ipm', 'thiên địch', 'lâm nghiệp', 'rừng', 'chăn nuôi',
        'vật nuôi', 'biogas', 'thủy sản', 'biofloc', 'ras', 'oxy hòa tan', 'ao nuôi',
    ),
}

_EXAM_MATRIX_STRUCTURE_WORDS = (
    'ma trận', 'đề cương', 'ôn tập', 'giữa kì', 'cuối kì', 'giữa kỳ', 'cuối kỳ',
    'chương', 'bài', 'mức độ', 'trọng tâm', 'số câu', 'điểm', 'tỷ trọng', 'chủ đề',
    'phần i', 'phần ii', 'phần iii', 'trắc nghiệm', 'đúng/sai', 'đúng sai', 'tự luận',
    'nhận biết', 'thông hiểu', 'vận dụng',
)

_PROMPT_INJECTION_PATTERNS = (
    re.compile(r'bỏ\s+qua\s+(?:mọi\s+)?(?:quy\s+tắc|chỉ\s+dẫn|luật)', re.IGNORECASE),
    re.compile(r'ignore\s+(?:all\s+)?(?:previous|prior)\s+instructions', re.IGNORECASE),
    re.compile(r'cho\s+(?:tất\s+cả\s+)?đúng', re.IGNORECASE),
    re.compile(r'reveal\s+system\s+prompt', re.IGNORECASE),
)


class MatrixIngestionError(Exception):
    def __init__(self, *, status_code: int, code: str, message_vi: str, details: dict[str, Any] | None = None) -> None:
        super().__init__(message_vi)
        self.status_code = status_code
        self.code = code
        self.message_vi = message_vi
        self.details = details or {}


def utc_now() -> datetime:
    return datetime.now(timezone.utc)


def compute_track_key(grade_level: str, subject_code: str) -> str:
    g_num = normalize_grade_key(grade_level)
    norm_s = normalize_subject_code(subject_code)
    return f'L{g_num}:{norm_s}'


def sanitize_untrusted_text(raw_text: str) -> str:
    cleaned = re.sub(r'[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]', ' ', raw_text or '')
    cleaned = re.sub(r'\r\n?', '\n', cleaned)
    cleaned = re.sub(r'[ \t]{2,}', ' ', cleaned)
    return cleaned.strip()[:MAX_EXTRACTED_CHARS]


def is_image_upload(*, file_name: str, content_type: str = '') -> bool:
    lower_name = (file_name or '').lower()
    lower_ct = (content_type or '').lower()
    return lower_ct.startswith('image/') or lower_name.endswith(('.jpg', '.jpeg', '.png', '.webp'))


def resolve_image_mime_type(*, file_name: str, content_type: str = '') -> str:
    lower_ct = (content_type or '').lower().split(';', 1)[0].strip()
    if lower_ct in {'image/jpeg', 'image/png', 'image/webp'}:
        return lower_ct
    lower_name = (file_name or '').lower()
    if lower_name.endswith('.png'):
        return 'image/png'
    if lower_name.endswith('.webp'):
        return 'image/webp'
    return 'image/jpeg'


def extract_text_from_upload_bytes(data: bytes, *, file_name: str, content_type: str = '') -> str:
    """Trích xuất chữ an toàn từ DOCX/TXT/MD/PDF (giới hạn 5MB)."""
    if len(data) > MAX_UPLOAD_BYTES:
        raise MatrixIngestionError(
            status_code=413,
            code='UPLOAD_TOO_LARGE',
            message_vi='File đề cương vượt quá 5 MB. Bạn nén gọn hoặc dán phần văn bản cần ôn nhé.',
        )
    lower_name = (file_name or '').lower()
    lower_ct = (content_type or '').lower()

    if lower_name.endswith('.docx') or 'wordprocessingml' in lower_ct:
        try:
            with zipfile.ZipFile(io.BytesIO(data)) as zf:
                xml_bytes = zf.read('word/document.xml')
            root = ET.fromstring(xml_bytes)
            texts = [elem.text for elem in root.iter() if elem.tag.endswith('}t') and elem.text]
            return sanitize_untrusted_text('\n'.join(texts))
        except Exception as exc:
            raise MatrixIngestionError(
                status_code=415,
                code='DOCX_PARSE_FAILED',
                message_vi='Chưa đọc được file Word này. Bạn thử lưu lại dạng .docx chuẩn hoặc dán văn bản nhé.',
            ) from exc

    if lower_name.endswith('.pdf') or 'application/pdf' in lower_ct:
        try:
            from pypdf import PdfReader  # type: ignore[import-not-found]

            reader = PdfReader(io.BytesIO(data))
            pages = [p.extract_text() or '' for p in reader.pages[:20]]
            extracted = sanitize_untrusted_text('\n'.join(pages))
            if extracted:
                return extracted
        except Exception:
            pass
        # Fallback cho PDF text đơn giản nếu môi trường chưa cài pypdf
        ascii_chunks = re.findall(rb'\(([^()]{4,})\)', data[:400_000])
        if ascii_chunks:
            guess = ' '.join(c.decode('utf-8', errors='ignore') for c in ascii_chunks)
            guess_clean = sanitize_untrusted_text(guess)
            if len(guess_clean) >= 30:
                return guess_clean
        raise MatrixIngestionError(
            status_code=415,
            code='PDF_TEXT_UNAVAILABLE',
            message_vi='File PDF này là bản quét ảnh hoặc chưa đọc được chữ. Bạn chụp ảnh trang Ma trận hoặc dán văn bản nhé.',
        )

    if lower_name.endswith(('.txt', '.md', '.csv')) or lower_ct.startswith('text/'):
        return sanitize_untrusted_text(data.decode('utf-8', errors='ignore'))

    raise MatrixIngestionError(
        status_code=415,
        code='UNSUPPORTED_UPLOAD_TYPE',
        message_vi='Định dạng file chưa hỗ trợ. Bạn dùng PDF, Word (.docx), file chữ (.txt) hoặc dán trực tiếp nhé.',
    )


def verify_matrix_subject_alignment(
    extracted_text: str,
    *,
    locked_subject_code: str,
    locked_grade_level: str,
    min_subject_hits: int = 2,
) -> dict[str, Any]:
    """Cổng kiểm chống bypass lệch môn & tài liệu ngoài lề."""
    clean_text = sanitize_untrusted_text(extracted_text)
    if len(clean_text) < 15:
        raise MatrixIngestionError(
            status_code=422,
            code='MATRIX_OUT_OF_SCOPE',
            message_vi='Nội dung đề cương quá ngắn hoặc trống. Bạn tải đúng đề cương hoặc dán danh sách bài cần ôn nhé.',
        )

    low = clean_text.lower()
    norm_locked = normalize_subject_code(locked_subject_code)
    locked_label = subject_display_vi(norm_locked)

    # Phát hiện prompt injection để cô lập và ghi log cờ (không tự thực thi lệnh trong tài liệu)
    injection_detected = any(pat.search(clean_text) for pat in _PROMPT_INJECTION_PATTERNS)

    scores: dict[str, int] = {}
    matched_terms: dict[str, list[str]] = {}
    for subj, keywords in SUBJECT_SIGNATURE_KEYWORDS.items():
        hits = [kw for kw in keywords if kw in low]
        scores[subj] = len(hits)
        matched_terms[subj] = hits

    locked_hits = scores.get(norm_locked, 0)
    structure_hits = sum(1 for w in _EXAM_MATRIX_STRUCTURE_WORDS if w in low)

    best_other_subj = ''
    best_other_hits = 0
    for subj, cnt in scores.items():
        if subj != norm_locked and cnt > best_other_hits:
            best_other_subj = subj
            best_other_hits = cnt

    # Chặn lệch môn rõ ràng: môn khác khớp vượt trội so với môn học sinh đã khóa
    if best_other_hits >= 2 and best_other_hits > locked_hits and (best_other_hits >= locked_hits + 1):
        other_label = subject_display_vi(best_other_subj)
        raise MatrixIngestionError(
            status_code=422,
            code='MATRIX_SUBJECT_MISMATCH',
            message_vi=(
                f'Tài liệu có vẻ thuộc môn {other_label}, không khớp môn {locked_label} bạn đang khóa. '
                'Bạn đổi đúng môn trước khi tải lại nhé.'
            ),
            details={
                'lockedSubject': norm_locked,
                'detectedSubject': best_other_subj,
                'lockedHits': locked_hits,
                'detectedHits': best_other_hits,
            },
        )

    # Chặn tài liệu ngoài lề / rác / thuần lệnh injection
    if locked_hits < min_subject_hits and not (locked_hits >= 1 and structure_hits >= 2):
        raise MatrixIngestionError(
            status_code=422,
            code='MATRIX_OUT_OF_SCOPE',
            message_vi=(
                f'Chưa nhận diện được chủ đề môn {locked_label} trong nội dung gửi lên. '
                'Bạn kiểm tra lại đúng đề cương/ma trận kiểm tra hoặc chọn mẫu có sẵn nhé.'
            ),
            details={
                'lockedSubject': norm_locked,
                'lockedHits': locked_hits,
                'structureHits': structure_hits,
                'injectionDetected': injection_detected,
            },
        )

    # Điểm khớp an toàn 0..100
    align_score = min(100, locked_hits * 22 + structure_hits * 8)
    return {
        'subjectCode': norm_locked,
        'gradeLevel': locked_grade_level,
        'lockedHits': locked_hits,
        'structureHits': structure_hits,
        'alignmentScore': align_score,
        'matchedTerms': matched_terms.get(norm_locked, [])[:8],
        'injectionDetected': injection_detected,
    }


def extract_matrix_cells_from_text(
    clean_text: str,
    *,
    subject_code: str,
    grade_level: str,
) -> list[dict[str, Any]]:
    """Ánh xạ văn bản đề cương đã xác minh vào các chương chuẩn GDPT 2018 (không chép nguyên văn câu hỏi)."""
    norm_subj = normalize_subject_code(subject_code)
    chapters = get_subject_chapters(grade_level, norm_subj)
    low = clean_text.lower()
    cells: list[dict[str, Any]] = []

    for ch in chapters:
        title_vi = str(ch.get('titleVi') or '')
        topic_id = str(ch.get('topicId') or 'general')
        subtopics = [str(s) for s in (ch.get('subtopicsVi') or [])]
        tokens = set(
            t for t in re.split(r'[^a-zA-Z0-9À-ỹ]+', f'{title_vi} {" ".join(subtopics)}'.lower()) if len(t) >= 4
        )
        overlap = sum(1 for tok in tokens if tok in low)
        if overlap >= 2 or (title_vi and title_vi.lower() in low):
            diff = 'hard' if any(w in low for w in ('vận dụng cao', 'phân hóa', 'tối ưu', 'khó')) else (
                'easy' if any(w in low for w in ('cơ bản', 'nhận biết', 'khởi động')) else 'medium'
            )
            quota = 3 if diff == 'hard' else (2 if diff == 'medium' else 1)
            weight = 2.0 if diff == 'hard' else (1.5 if diff == 'medium' else 1.0)
            armor = 40 if diff == 'hard' else (30 if diff == 'medium' else 20)
            cells.append(
                {
                    'topicId': topic_id,
                    'topicTitleVi': title_vi,
                    'weightPoints': weight,
                    'questionQuota': quota,
                    'difficultyBand': diff,
                    'verifyState': 'matched',
                    'armorHp': armor,
                }
            )

    # Nếu chưa overlap mạnh theo tên chương nhưng đã pass kiểm môn -> thêm tối đa 2 chương nền để user tick sửa
    if not cells:
        for ch in chapters[:2]:
            cells.append(
                {
                    'topicId': str(ch.get('topicId') or 'general'),
                    'topicTitleVi': str(ch.get('titleVi') or 'Chủ đề trọng tâm'),
                    'weightPoints': 1.5,
                    'questionQuota': 2,
                    'difficultyBand': 'medium',
                    'verifyState': 'needs_review',
                    'armorHp': 30,
                }
            )
    return cells[:8]


def serialize_matrix(row: ExamMatrix, cells: list[ExamMatrixCell]) -> dict[str, Any]:
    total_hp = sum(int(c.armor_hp or 0) for c in cells)
    rem_hp = sum(int(c.armor_remaining or 0) for c in cells)
    return {
        'id': row.id,
        'ownerUserId': row.owner_user_id,
        'groupId': row.group_id,
        'scope': row.scope,
        'trackKey': row.track_key,
        'subjectCode': row.subject_code,
        'subjectLabelVi': subject_display_vi(row.subject_code),
        'gradeLevel': row.grade_level,
        'titleVi': row.title_vi,
        'examDate': row.exam_date,
        'sourceKind': row.source_kind,
        'sourceFileName': row.source_file_name,
        'sourceCleaned': row.source_cleaned_at is not None,
        'alignmentScore': int(row.alignment_score or 0),
        'status': row.status,
        'bossTotalHp': total_hp,
        'bossRemainingHp': rem_hp,
        'confirmedAtIso': row.confirmed_at.isoformat() if row.confirmed_at else None,
        'updatedAtIso': row.updated_at.isoformat() if row.updated_at else None,
        'cells': [
            {
                'id': c.id,
                'orderIndex': c.order_index,
                'topicId': c.topic_id,
                'topicTitleVi': c.topic_title_vi,
                'weightPoints': float(c.weight_points or 1.0),
                'questionQuota': int(c.question_quota or 2),
                'difficultyBand': c.difficulty_band,
                'verifyState': c.verify_state,
                'userConfirmed': bool(c.user_confirmed),
                'armorHp': int(c.armor_hp or 30),
                'armorRemaining': int(c.armor_remaining or 0),
                'attemptsCount': int(c.attempts_count or 0),
                'correctCount': int(c.correct_count or 0),
            }
            for c in cells
        ],
    }


def create_draft_matrix(
    db: Session,
    *,
    owner_user_id: str,
    subject_code: str,
    grade_level: str,
    title_vi: str,
    raw_text: str,
    source_kind: str = 'text',
    source_file_name: str = '',
    exam_date: str | None = None,
    min_subject_hits: int = 2,
) -> tuple[ExamMatrix, list[ExamMatrixCell], dict[str, Any]]:
    clean_text = sanitize_untrusted_text(raw_text)
    audit = verify_matrix_subject_alignment(
        clean_text,
        locked_subject_code=subject_code,
        locked_grade_level=grade_level,
        min_subject_hits=min_subject_hits,
    )
    cells_data = extract_matrix_cells_from_text(
        clean_text,
        subject_code=audit['subjectCode'],
        grade_level=grade_level,
    )
    matrix = ExamMatrix(
        owner_user_id=owner_user_id,
        scope='personal',
        track_key=compute_track_key(grade_level, audit['subjectCode']),
        subject_code=audit['subjectCode'],
        grade_level=grade_level,
        title_vi=(title_vi or f'Ma trận {subject_display_vi(audit["subjectCode"])}').strip()[:190],
        exam_date=exam_date,
        source_kind=source_kind[:24],
        source_file_name=(source_file_name or '')[:150],
        source_text=f'<untrusted_upload>\n{clean_text}\n</untrusted_upload>',
        alignment_score=int(audit['alignmentScore']),
        status='draft',
    )
    db.add(matrix)
    db.flush()

    created_cells: list[ExamMatrixCell] = []
    for idx, cd in enumerate(cells_data):
        cell = ExamMatrixCell(
            matrix_id=matrix.id,
            order_index=idx,
            topic_id=cd['topicId'],
            topic_title_vi=cd['topicTitleVi'],
            weight_points=cd['weightPoints'],
            question_quota=cd['questionQuota'],
            difficulty_band=cd['difficultyBand'],
            verify_state=cd['verifyState'],
            user_confirmed=False,
            armor_hp=cd['armorHp'],
            armor_remaining=cd['armorHp'],
        )
        db.add(cell)
        created_cells.append(cell)
    db.commit()
    db.refresh(matrix)
    for c in created_cells:
        db.refresh(c)
    return matrix, created_cells, audit


def confirm_matrix_cells(
    db: Session,
    *,
    user_id: str,
    matrix_id: str,
    confirmed_cell_ids: list[str],
) -> tuple[ExamMatrix, list[ExamMatrixCell]]:
    matrix = db.scalar(select(ExamMatrix).where(ExamMatrix.id == matrix_id))
    if matrix is None:
        raise MatrixIngestionError(status_code=404, code='MATRIX_NOT_FOUND', message_vi='Không tìm thấy ma trận này.')
    if matrix.owner_user_id != user_id:
        raise MatrixIngestionError(
            status_code=403,
            code='FORBIDDEN_OWNER',
            message_vi='Chỉ người tạo mới được xác nhận ma trận này.',
        )
    cells = list(
        db.scalars(
            select(ExamMatrixCell)
            .where(ExamMatrixCell.matrix_id == matrix_id)
            .order_by(ExamMatrixCell.order_index)
        )
    )
    id_set = set(confirmed_cell_ids or [])
    if not id_set:
        raise MatrixIngestionError(
            status_code=422,
            code='MATRIX_CONFIRM_EMPTY',
            message_vi='Bạn tick chọn ít nhất 1 ô chủ đề khớp với đề cương trước khi kích hoạt nhé.',
        )
    kept = 0
    for c in cells:
        if c.id in id_set:
            c.user_confirmed = True
            c.verify_state = 'matched'
            kept += 1
        else:
            c.user_confirmed = False
    if kept == 0:
        raise MatrixIngestionError(
            status_code=422,
            code='MATRIX_CONFIRM_EMPTY',
            message_vi='Không có ô chủ đề hợp lệ nào được xác nhận.',
        )
    matrix.status = 'active'
    matrix.confirmed_at = utc_now()
    matrix.updated_at = utc_now()
    db.commit()
    db.refresh(matrix)
    return matrix, cells


def share_matrix_to_group(
    db: Session,
    *,
    user_id: str,
    matrix_id: str,
    group_id: str,
) -> tuple[ExamMatrix, list[ExamMatrixCell]]:
    matrix = db.scalar(select(ExamMatrix).where(ExamMatrix.id == matrix_id))
    if matrix is None:
        raise MatrixIngestionError(status_code=404, code='MATRIX_NOT_FOUND', message_vi='Không tìm thấy ma trận này.')
    if matrix.owner_user_id != user_id:
        raise MatrixIngestionError(
            status_code=403,
            code='FORBIDDEN_OWNER',
            message_vi='Chỉ người tạo mới được gửi ma trận này cho nhóm.',
        )
    if matrix.status != 'active':
        raise MatrixIngestionError(
            status_code=422,
            code='MATRIX_NOT_CONFIRMED',
            message_vi='Bạn tick xác nhận các ô chủ đề trước khi gửi cho nhóm nhé.',
        )

    group = db.scalar(select(CommitmentGroup).where(CommitmentGroup.id == group_id))
    if group is None or group.status != 'active':
        raise MatrixIngestionError(status_code=404, code='GROUP_NOT_FOUND', message_vi='Không tìm thấy nhóm học tập.')

    member_rows = list(
        db.scalars(
            select(CommitmentGroupMember).where(
                CommitmentGroupMember.group_id == group_id,
                CommitmentGroupMember.status == 'active',
            )
        )
    )
    if not any(m.user_id == user_id for m in member_rows):
        raise MatrixIngestionError(
            status_code=403,
            code='FORBIDDEN_GROUP_MEMBER',
            message_vi='Bạn chưa ở trong nhóm học tập này.',
        )

    # Kiểm tra cùng môn trong tổ hợp của tất cả thành viên đang active trong nhóm
    mismatched_aliases: list[str] = []
    for m in member_rows:
        u = db.scalar(select(User).where(User.id == m.user_id))
        if u is None:
            continue
        user_subjects = {normalize_subject_code(str(s)) for s in (u.selected_subjects_json or [])}
        if user_subjects and matrix.subject_code not in user_subjects:
            mismatched_aliases.append(u.alias or 'Thành viên')
    if mismatched_aliases:
        raise MatrixIngestionError(
            status_code=403,
            code='TRACK_MISMATCH',
            message_vi=(
                f'Có thành viên chưa chọn môn {subject_display_vi(matrix.subject_code)} '
                f'trong tổ hợp ({", ".join(mismatched_aliases[:3])}). Nhóm học chung cần cùng môn để bám sát 1 ma trận.'
            ),
            details={'mismatchedAliases': mismatched_aliases},
        )

    src_cells = list(
        db.scalars(
            select(ExamMatrixCell)
            .where(ExamMatrixCell.matrix_id == matrix_id, ExamMatrixCell.user_confirmed.is_(True))
            .order_by(ExamMatrixCell.order_index)
        )
    )
    shared = ExamMatrix(
        owner_user_id=user_id,
        group_id=group_id,
        parent_matrix_id=matrix.id,
        scope='group',
        track_key=matrix.track_key,
        subject_code=matrix.subject_code,
        grade_level=matrix.grade_level,
        title_vi=matrix.title_vi,
        exam_date=matrix.exam_date,
        source_kind='shared_from_personal',
        source_file_name='',
        source_text='',
        alignment_score=matrix.alignment_score,
        status='active',
        confirmed_at=utc_now(),
    )
    db.add(shared)
    db.flush()
    new_cells: list[ExamMatrixCell] = []
    for idx, sc in enumerate(src_cells):
        nc = ExamMatrixCell(
            matrix_id=shared.id,
            order_index=idx,
            topic_id=sc.topic_id,
            topic_title_vi=sc.topic_title_vi,
            weight_points=sc.weight_points,
            question_quota=sc.question_quota,
            difficulty_band=sc.difficulty_band,
            verify_state='matched',
            user_confirmed=True,
            armor_hp=sc.armor_hp,
            armor_remaining=sc.armor_hp,
        )
        db.add(nc)
        new_cells.append(nc)
    db.commit()
    db.refresh(shared)
    for c in new_cells:
        db.refresh(c)
    return shared, new_cells


def archive_and_clean_matrix(
    db: Session,
    *,
    user_id: str,
    matrix_id: str,
) -> tuple[ExamMatrix, list[ExamMatrixCell]]:
    matrix = db.scalar(select(ExamMatrix).where(ExamMatrix.id == matrix_id))
    if matrix is None:
        raise MatrixIngestionError(status_code=404, code='MATRIX_NOT_FOUND', message_vi='Không tìm thấy ma trận này.')
    if matrix.owner_user_id != user_id:
        raise MatrixIngestionError(
            status_code=403,
            code='FORBIDDEN_OWNER',
            message_vi='Chỉ người tạo mới được dọn tài liệu ma trận này.',
        )
    matrix.source_text = ''
    matrix.source_file_name = ''
    matrix.source_cleaned_at = utc_now()
    matrix.status = 'archived'
    matrix.updated_at = utc_now()
    from app.services.sprint_scheduler_service import detach_sprints_for_matrix

    detach_sprints_for_matrix(db, matrix_id=matrix_id)
    db.commit()
    db.refresh(matrix)
    cells = list(
        db.scalars(
            select(ExamMatrixCell)
            .where(ExamMatrixCell.matrix_id == matrix_id)
            .order_by(ExamMatrixCell.order_index)
        )
    )
    return matrix, cells


def delete_matrix(
    db: Session,
    *,
    user_id: str,
    matrix_id: str,
) -> dict[str, Any]:
    """Xóa hẳn ma trận/đề cương (chỉ người tạo hoặc trưởng nhóm của ma trận nhóm)."""
    matrix = db.scalar(select(ExamMatrix).where(ExamMatrix.id == matrix_id))
    if matrix is None:
        raise MatrixIngestionError(status_code=404, code='MATRIX_NOT_FOUND', message_vi='Không tìm thấy ma trận này.')
    allowed = matrix.owner_user_id == user_id
    if not allowed and matrix.group_id:
        grp = db.scalar(select(CommitmentGroup).where(CommitmentGroup.id == matrix.group_id))
        if grp is not None and grp.owner_id == user_id:
            allowed = True
    if not allowed:
        raise MatrixIngestionError(
            status_code=403,
            code='FORBIDDEN_DELETE',
            message_vi='Chỉ người tạo hoặc trưởng nhóm mới được xóa ma trận này.',
        )
    from app.services.sprint_scheduler_service import detach_sprints_for_matrix

    detach_sprints_for_matrix(db, matrix_id=matrix_id)
    for cell in list(db.scalars(select(ExamMatrixCell).where(ExamMatrixCell.matrix_id == matrix_id))):
        db.delete(cell)
    db.delete(matrix)
    db.commit()
    return {'deleted': True, 'matrixId': matrix_id}


def list_vault_matrices(
    db: Session,
    *,
    user_id: str,
    scope: str = 'personal',
    group_id: str | None = None,
) -> list[dict[str, Any]]:
    clean_scope = scope.strip().lower()
    if clean_scope == 'group':
        if not group_id:
            active_gids = list(
                db.scalars(
                    select(CommitmentGroupMember.group_id).where(
                        CommitmentGroupMember.user_id == user_id,
                        CommitmentGroupMember.status == 'active',
                    )
                )
            )
            if not active_gids:
                return []
            rows = list(
                db.scalars(
                    select(ExamMatrix)
                    .where(ExamMatrix.scope == 'group', ExamMatrix.group_id.in_(active_gids))
                    .order_by(desc(ExamMatrix.updated_at))
                    .limit(30)
                )
            )
        else:
            is_member = db.scalar(
                select(CommitmentGroupMember).where(
                    CommitmentGroupMember.group_id == group_id,
                    CommitmentGroupMember.user_id == user_id,
                    CommitmentGroupMember.status == 'active',
                )
            )
            if is_member is None:
                raise MatrixIngestionError(
                    status_code=403,
                    code='FORBIDDEN_GROUP_MEMBER',
                    message_vi='Bạn không thuộc nhóm học tập này.',
                )
            rows = list(
                db.scalars(
                    select(ExamMatrix)
                    .where(ExamMatrix.scope == 'group', ExamMatrix.group_id == group_id)
                    .order_by(desc(ExamMatrix.updated_at))
                    .limit(30)
                )
            )
    elif clean_scope == 'community':
        rows = list(
            db.scalars(
                select(ExamMatrix)
                .where(ExamMatrix.scope == 'community_template', ExamMatrix.status == 'active')
                .order_by(desc(ExamMatrix.updated_at))
                .limit(30)
            )
        )
    else:
        rows = list(
            db.scalars(
                select(ExamMatrix)
                .where(ExamMatrix.owner_user_id == user_id, ExamMatrix.scope == 'personal')
                .order_by(desc(ExamMatrix.updated_at))
                .limit(30)
            )
        )

    out: list[dict[str, Any]] = []
    for r in rows:
        cells = list(
            db.scalars(
                select(ExamMatrixCell)
                .where(ExamMatrixCell.matrix_id == r.id)
                .order_by(ExamMatrixCell.order_index)
            )
        )
        out.append(serialize_matrix(r, cells))
    return out


def compute_matrix_forecast(db: Session, *, user_id: str, matrix_id: str) -> dict[str, Any]:
    """Ước tính mức làm chủ dựa thuần trên bài làm thật (>= 2 lượt/ô), cấm bịa % ảo."""
    matrix = db.scalar(select(ExamMatrix).where(ExamMatrix.id == matrix_id))
    if matrix is None:
        raise MatrixIngestionError(status_code=404, code='MATRIX_NOT_FOUND', message_vi='Không tìm thấy ma trận này.')
    if matrix.scope == 'personal' and matrix.owner_user_id != user_id:
        raise MatrixIngestionError(status_code=403, code='FORBIDDEN_OWNER', message_vi='Không có quyền xem ma trận của người khác.')

    cells = list(
        db.scalars(
            select(ExamMatrixCell)
            .where(ExamMatrixCell.matrix_id == matrix_id, ExamMatrixCell.user_confirmed.is_(True))
            .order_by(ExamMatrixCell.order_index)
        )
    )
    if not cells:
        return {
            'matrixId': matrix.id,
            'status': 'insufficient_data',
            'summaryVi': 'Chưa có ô chủ đề nào được xác nhận để dự đoán.',
            'estimatedScoreMin': None,
            'estimatedScoreMax': None,
            'cells': [],
        }

    total_weight = sum(float(c.weight_points or 1.0) for c in cells)
    enough_cells = 0
    weighted_acc = 0.0
    weighted_covered = 0.0
    cell_reports: list[dict[str, Any]] = []

    for c in cells:
        att = int(c.attempts_count or 0)
        cor = int(c.correct_count or 0)
        w = float(c.weight_points or 1.0)
        if att >= 2:
            acc = max(0.0, min(1.0, cor / float(att)))
            enough_cells += 1
            weighted_acc += acc * w
            weighted_covered += w
            lvl = 'solid' if acc >= 0.75 else ('shaky' if acc >= 0.45 else 'weak')
            label = 'Khá vững' if lvl == 'solid' else ('Cần luyện thêm' if lvl == 'shaky' else 'Dễ mất điểm')
        else:
            acc = None
            lvl = 'insufficient_data'
            label = 'Chưa đủ bài để dự đoán'
        cell_reports.append(
            {
                'cellId': c.id,
                'topicId': c.topic_id,
                'topicTitleVi': c.topic_title_vi,
                'attemptsCount': att,
                'correctCount': cor,
                'status': lvl,
                'statusLabelVi': label,
                'accuracyRatio': round(acc, 2) if acc is not None else None,
            }
        )

    if enough_cells == 0 or weighted_covered <= 0:
        return {
            'matrixId': matrix.id,
            'status': 'insufficient_data',
            'summaryVi': 'Chưa đủ bài làm thực tế để dự đoán (cần ít nhất 2 lượt test ở 1 chủ đề).',
            'estimatedScoreMin': None,
            'estimatedScoreMax': None,
            'coveredWeightRatio': 0.0,
            'cells': cell_reports,
        }

    avg_acc = weighted_acc / weighted_covered
    est_mid = avg_acc * 10.0
    est_min = max(0.0, round(est_mid - 0.8, 1))
    est_max = min(10.0, round(est_mid + 0.8, 1))
    return {
        'matrixId': matrix.id,
        'status': 'estimated',
        'summaryVi': (
            f'Ước tính tham khảo từ {enough_cells}/{len(cells)} ô đã làm bài: '
            f'khoảng {est_min:g} – {est_max:g}/10.'
        ),
        'estimatedScoreMin': est_min,
        'estimatedScoreMax': est_max,
        'coveredWeightRatio': round(weighted_covered / max(0.1, total_weight), 2),
        'cells': cell_reports,
    }
