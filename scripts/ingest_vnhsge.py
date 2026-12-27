"""Pipeline nạp & chuyển thể kho đề gốc VNHSGE thành khuôn mẫu kiến thức nền (`vnhsge_templates`).

Tuân thủ nghiêm ngặt quy tắc bản quyền & sản phẩm (`AGENTS.md §3` & `T136 §1`):
1. Tự động đọc từ `data/research/raw/vnhsge` (hoặc `git clone --depth 1 https://github.com/Xdao85/VNHSGE`
   vào thư mục nghiên cứu gitignored nếu máy chưa có).
2. Quét đầy đủ TẤT CẢ các môn THPT trong VNHSGE (`Mathematics`, `Physics`, `Chemistry`, `Biology`,
   `History`, `Geography`, `CivicEducation`, `English`, `Literature`).
3. Phân loại tự động theo `subject`, `grade` (`10`, `11`, `12`) và `topic` chuẩn GDPT 2018.
4. **Chuyển thể thành Reference Template (`neverServeVerbatim = True`)**:
   - Bóc tách phần dẫn, ẩn số liệu cụ thể thành `<NUM>`, loại bỏ toàn bộ lựa chọn A/B/C/D nguyên văn,
     trích xuất từ khóa học thuật và khung giải thích khái niệm từ `Explanation`.
   - Tuyệt đối KHÔNG hiển thị nguyên văn câu hỏi cũ cho người dùng cuối; chỉ dùng làm khuôn mẫu
     kiến thức nền cho `services/question_generator.py`.
"""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
API_DIR = ROOT / 'services' / 'api'
if str(API_DIR) not in sys.path:
    sys.path.insert(0, str(API_DIR))

from app.services.firestore_bank_store import FirestoreBankStore  # noqa: E402

VNHSGE_GIT_URL = 'https://github.com/Xdao85/VNHSGE.git'
DEFAULT_RAW_DIR = ROOT / 'data' / 'research' / 'raw' / 'vnhsge'

FOLDER_TO_SUBJECT_CODE: dict[str, str] = {
    'mathematics': 'TOAN',
    'math': 'TOAN',
    'physics': 'VAT_LY',
    'chemistry': 'HOA_HOC',
    'biology': 'SINH_HOC',
    'history': 'LICH_SU',
    'geography': 'DIA_LY',
    'civiceducation': 'GDKT_PL',
    'civic_education': 'GDKT_PL',
    'english': 'TIENG_ANH',
    'literature': 'NGU_VAN',
}

# Bảng phân loại (grade, topic_id, topic_title_vi, keywords) theo chuẩn GDPT 2018 cho cả 9 môn
SUBJECT_TOPIC_RULES: dict[str, list[tuple[str, str, str, tuple[str, ...]]]] = {
    'TOAN': [
        ('12', 'vecto_khong_gian_oxyz', 'Vectơ & Hệ trục tọa độ Oxyz', ('oxyz', 'mặt cầu', 'mặt phẳng', 'đường thẳng trong không gian', 'pháp tuyến', 'chỉ phương')),
        ('12', 'nguyen_ham_tich_phan', 'Nguyên hàm, Tích phân & Ứng dụng hình học', ('nguyên hàm', 'tích phân', 'diện tích hình phẳng', 'thể tích khối tròn xoay')),
        ('12', 'xac_suat_co_dieu_kien', 'Xác suất có điều kiện & Công thức Bayes', ('xác suất', 'biến cố', 'ngẫu nhiên')),
        ('12', 'mau_so_lieu_ghep_nhom', 'Các số đặc trưng mẫu số liệu ghép nhóm', ('tứ phân vị', 'phương sai', 'độ lệch chuẩn', 'ghép nhóm', 'trung vị')),
        ('12', 'khao_sat_ham_so', 'Ứng dụng đạo hàm khảo sát & Tiệm cận hàm số', ('tiệm cận', 'cực trị', 'đồng biến', 'nghịch biến', 'cực đại', 'cực tiểu', 'giá trị lớn nhất', 'giá trị nhỏ nhất')),
        ('11', 'mu_va_logarit', 'Hàm số mũ, Lôgarit & Phương trình', ('lôgarit', 'log_', 'ln ', 'hàm số mũ')),
        ('11', 'day_so_cap_so', 'Dãy số, Cấp số cộng & Cấp số nhân', ('cấp số cộng', 'cấp số nhân', 'công sai', 'công bội')),
        ('11', 'gioi_han_lien_tuc', 'Giới hạn & Hàm số liên tục', ('lim ', 'giới hạn', 'liên tục')),
        ('11', 'luong_giac', 'Hàm số & Phương trình lượng giác', ('sin ', 'cos ', 'tan ', 'cot ', 'lượng giác')),
        ('11', 'hinh_khong_gian_quan_he', 'Quan hệ song song, vuông góc & Thể tích khối đa diện', ('hình chóp', 'lăng trụ', 'vuông góc với mặt', 'khoảng cách từ điểm')),
        ('10', 'to_hop_nhi_thuc', 'Đại số tổ hợp & Nhị thức Newton', ('tổ hợp', 'chỉnh hợp', 'hoán vị', 'nhị thức')),
        ('10', 'toa_do_mat_phang_oxy', 'Phương pháp tọa độ trong mặt phẳng Oxy & Conic', ('trong mặt phẳng oxy', 'elip', 'hypebol', 'parabol', 'đường tròn')),
        ('10', 'he_thuc_luong_vecto', 'Hệ thức lượng tam giác & Vectơ phẳng', ('bán kính đường tròn ngoại tiếp', 'tích vô hướng', 'tam giác abc')),
    ],
    'VAT_LY': [
        ('12', 'vat_ly_nhiet', 'Vật lí nhiệt & Nội năng', ('nhiệt dung', 'nhiệt lượng', 'nóng chảy', 'hóa hơi', 'nội năng')),
        ('12', 'khi_ly_tuong', 'Mô hình động học phân tử & Khí lý tưởng', ('khí lí tưởng', 'khí lý tưởng', 'đẳng nhiệt', 'đẳng tích', 'đẳng áp', 'kelvin', 'áp suất khí')),
        ('12', 'tu_truong_cam_ung', 'Từ trường & Cảm ứng điện từ', ('từ thông', 'cảm ứng từ', 'lực từ', 'suất điện động cảm ứng', 'dòng điện xoay chiều', 'máy biến áp')),
        ('12', 'vat_ly_hat_nhan', 'Vật lí hạt nhân & Phóng xạ', ('hạt nhân', 'phóng xạ', 'chu kì bán rã', 'độ hụt khối', 'năng lượng liên kết', 'phân hạch', 'nhiệt hạch')),
        ('11', 'dao_dong_co', 'Dao động điều hòa & Năng lượng dao động', ('dao động điều hòa', 'con lắc', 'biên độ', 'tần số góc')),
        ('11', 'song_co_anh_sang', 'Sóng cơ, Sóng điện từ & Giao thoa sóng', ('bước sóng', 'giao thoa', 'sóng dừng', 'sóng âm', 'khe young')),
        ('11', 'dien_truong_mach_dien', 'Điện trường, Tụ điện & Dòng điện không đổi', ('điện tích', 'cường độ điện trường', 'tụ điện', 'định luật ôm', 'nguồn điện')),
        ('10', 'dong_luc_hoc_nang_luong', 'Động lực học, Công - Năng lượng & Động lượng', ('gia tốc', 'định luật newton', 'động năng', 'thế năng', 'động lượng')),
    ],
    'HOA_HOC': [
        ('12', 'este_lipid', 'Ester – Lipid & Xà phòng hóa', ('este', 'ester', 'chất béo', 'xà phòng', 'triolein', 'tristearin', 'thủy phân')),
        ('12', 'carbohydrate', 'Carbohydrate (Glucose, Tinh bột, Cellulose)', ('glucozơ', 'glucose', 'saccarozơ', 'tinh bột', 'xenlulozơ', 'tráng bạc', 'lên men')),
        ('12', 'amine_amino_protein', 'Amine, Amino acid, Peptide & Protein', ('amin', 'amino axit', 'amino acid', 'peptit', 'protein', 'anilin')),
        ('12', 'polymer', 'Polymer & Vật liệu polymer', ('polime', 'polymer', 'trùng hợp', 'trùng ngưng', 'tơ ', 'cao su')),
        ('12', 'dien_hoa_kim_loai', 'Pin điện, Điện phân & Đại cương kim loại', ('điện phân', 'ăn mòn', 'pin điện', 'thế điện cực', 'sắt', 'nhôm', 'kiềm thổ')),
        ('11', 'can_bang_hoa_hoc_ph', 'Cân bằng hóa học, Điện li & pH', ('cân bằng', 'điện li', 'ph ', 'chuẩn độ', 'amoniac', 'nitric', 'sunfuric')),
        ('11', 'dan_xuat_hydrocarbon', 'Hydrocarbon, Alcohol, Phenol & Hợp chất Carbonyl', ('ankan', 'anken', 'ankin', 'ancol', 'phenol', 'anđehit', 'axit cacboxylic')),
        ('10', 'cau_tao_nguyen_tu_nhiet_hoa', 'Cấu tạo nguyên tử, Liên kết & Nhiệt hóa học', ('nguyên tử', 'cấu hình electron', 'bảng tuần hoàn', 'oxi hóa - khử', 'enthalpy')),
    ],
    'SINH_HOC': [
        ('12', 'di_truyen_phan_tu', 'Di truyền phân tử (DNA, Phiên mã, Dịch mã, Đột biến gen)', ('adn', 'dna', 'marn', 'phiên mã', 'dịch mã', 'đột biến gen', 'operon', 'nhiễm sắc thể')),
        ('12', 'quy_luat_di_truyen_quan_the', 'Quy luật di truyền, Di truyền quần thể & Di truyền người', ('menđen', 'menden', 'liên kết gen', 'hoán vị gen', 'cân bằng di truyền', 'phả hệ')),
        ('12', 'tien_hoa_sinh_thai', 'Tiến hóa & Sinh thái học', ('chọn lọc tự nhiên', 'hình thành loài', 'quần thể sinh vật', 'quần xã', 'chuỗi thức ăn', 'hệ sinh thái')),
        ('11', 'trao_doi_chat_cam_ung', 'Trao đổi chất, Quang hợp, Hô hấp & Tuần hoàn', ('quang hợp', 'hô hấp', 'thoát hơi nước', 'hấp thụ khoáng', 'tuần hoàn', 'huyết áp')),
        ('10', 'sinh_hoc_te_bao', 'Sinh học tế bào & Vi sinh vật', ('tế bào', 'nguyên phân', 'giảm phân', 'enzim', 'vi sinh vật')),
    ],
    'LICH_SU': [
        ('12', 'the_gioi_trong_va_sau_chien_tranh_lanh', 'Thế giới trong và sau Chiến tranh lạnh & Liên hợp quốc', ('liên hợp quốc', 'chiến tranh lạnh', 'trật tự hai cực', 'ianta', 'toàn cầu hóa')),
        ('12', 'asean_hoi_nhap', 'ASEAN: Những chặng đường lịch sử & Hội nhập', ('asean', 'đông nam á', 'hiến chương asean', 'cộng đồng asean')),
        ('12', 'cach_mang_thang_tam_khang_chien', 'Cách mạng tháng Tám 1945 & Kháng chiến 1945–1975', ('cách mạng tháng tám', 'điện biên phủ', 'hiệp định giơnevơ', 'hiệp định pari', '1954', '1975', 'đồng khởi')),
        ('12', 'cong_cuoc_doi_moi_ngoai_giao', 'Công cuộc Đổi mới từ 1986 & Ngoại giao Việt Nam', ('đổi mới', '1986', 'hội nhập quốc tế', 'ngoại giao', 'hồ chí minh')),
        ('11', 'chu_nghia_xa_hoi_khang_chien_chong_ngoai_xam', 'Chủ nghĩa xã hội & Chiến tranh bảo vệ Tổ quốc trong lịch sử VN', ('bạch đằng', 'như nguyệt', 'đống đa', 'nhà trần', 'quang trung')),
    ],
    'DIA_LY': [
        ('12', 'dia_ly_tu_nhien_viet_nam', 'Địa lí tự nhiên Việt Nam & Biến đổi khí hậu', ('nhiệt đới ẩm gió mùa', 'địa hình', 'biển đông', 'thiên tai', 'biến đổi khí hậu')),
        ('12', 'dia_ly_dan_cu_nganh_kinh_te', 'Địa lí dân cư & Các ngành kinh tế Việt Nam', ('dân số', 'đô thị hóa', 'lao động', 'nông nghiệp', 'công nghiệp', 'giao thông', 'du lịch', 'xuất khẩu')),
        ('12', 'dia_ly_cac_vung_kinh_te', 'Phát triển bền vững các vùng kinh tế Việt Nam', ('đồng bằng sông hồng', 'đồng bằng sông cửu long', 'tây nguyên', 'đông nam bộ', 'duyên hải', 'trung du')),
        ('11', 'dia_ly_khu_vuc_the_gioi', 'Địa lí khu vực và quốc gia trên thế giới', ('hoa kì', 'liên minh châu âu', 'nhật bản', 'trung quốc')),
    ],
    'GDKT_PL': [
        ('12', 'tang_truong_hoi_nhap_bao_hiem', 'Tăng trưởng kinh tế, Hội nhập quốc tế & Bảo hiểm - An sinh xã hội', ('tăng trưởng kinh tế', 'hội nhập', 'bảo hiểm', 'an sinh xã hội', 'quản lí thu chi')),
        ('12', 'quyen_nghia_vu_cong_dan_phap_luat', 'Quyền và nghĩa vụ công dân về Kinh tế, Văn hóa, Xã hội & Pháp luật quốc tế', ('quyền công dân', 'khiếu nại', 'tố cáo', 'bầu cử', 'vi phạm pháp luật', 'trách nhiệm pháp lí', 'kinh doanh')),
        ('11', 'canh_tranh_cung_cau_lam_phat', 'Cạnh tranh, Cung – Cầu, Lạm phát & Thất nghiệp', ('cung - cầu', 'cạnh tranh', 'lạm phát', 'thất nghiệp', 'đạo đức kinh doanh')),
        ('10', 'co_che_thi_truong_hien_phap', 'Cơ chế thị trường, Ngân sách nhà nước & Hiến pháp', ('thị trường', 'ngân sách', 'tín dụng', 'hiến pháp', 'hệ thống pháp luật')),
    ],
    'TIENG_ANH': [
        ('12', 'reading_comprehension_inference', 'Reading Comprehension & Inference (Chuẩn QĐ 764)', ('read the following passage', 'closest in meaning', 'inferred from the passage', 'main idea')),
        ('12', 'announcement_leaflet_cloze', 'Guided Cloze: Announcement, Leaflet & Article', ('read the following', 'blank', 'numbered space')),
        ('12', 'sentence_paragraph_arrangement', 'Dialogue, Letter & Paragraph Arrangement', ('communication', 'exchange', 'speaking')),
        ('12', 'grammar_vocabulary_collocation', 'Advanced Grammar, Inversion, Participles & Collocations', ('hardly', 'no sooner', 'if ', 'wish', 'although', 'despite', 'phrasal', 'preposition')),
    ],
    'NGU_VAN': [
        ('12', 'doc_hieu_van_ban_nghi_luan', 'Đọc hiểu văn bản thông tin / nghị luận & Biện pháp tu từ', ('biện pháp tu từ', 'ẩn dụ', 'hoán dụ', 'điệp', 'phương thức biểu đạt', 'thao tác lập luận')),
        ('12', 'nghi_luan_xa_hoi_van_hoc', 'Nghị luận xã hội & Phân tích tác phẩm văn học hiện đại', ('nghị luận', 'thông điệp', 'nhân vật', 'hình tượng thơ')),
    ],
}

CHOICE_SPLIT_RE = re.compile(r'(?:\n|\t|\s{2,})[A-D][\.\:\)]\s*')
QUESTION_PREFIX_RE = re.compile(r'^\s*Câu\s+\d+\s*[\:\.]?\s*', flags=re.IGNORECASE)
NUMBER_TOKEN_RE = re.compile(r'(?<![A-Za-z_])-?\d+(?:[\.,]\d+)?(?![A-Za-z_])')


def ensure_vnhsge_repository(
    raw_dir: Path,
    *,
    allow_git_clone: bool = True,
    allow_git_pull: bool = False,
) -> Path:
    json_root = raw_dir / 'Dataset' / 'VNHSGE-V' / 'JSON format'
    if json_root.is_dir():
        if allow_git_pull and (raw_dir / '.git').is_dir():
            subprocess.run(
                ['git', '-C', str(raw_dir), 'pull', '--ff-only'],
                check=False,
                timeout=120,
            )
        return json_root
    if not allow_git_clone:
        raise FileNotFoundError(f'VNHSGE dataset directory not found: {json_root}')
    raw_dir.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        ['git', 'clone', '--depth', '1', VNHSGE_GIT_URL, str(raw_dir)],
        check=True,
        timeout=180,
    )
    if not json_root.is_dir():
        raise FileNotFoundError(f'Cloned VNHSGE repository missing expected path: {json_root}')
    return json_root


def classify_grade_and_topic(subject_code: str, stem_text: str, explanation_text: str) -> tuple[str, str, str]:
    haystack = f'{stem_text} {explanation_text}'.lower()
    rules = SUBJECT_TOPIC_RULES.get(subject_code, [])
    for grade, topic_id, topic_title_vi, keywords in rules:
        if any(kw in haystack for kw in keywords):
            return grade, topic_id, topic_title_vi
    # Mặc định kho đề thi THPT Quốc gia thuộc trọng tâm Lớp 12
    if rules:
        first_grade, first_tid, first_title, _ = rules[0]
        return first_grade, first_tid, first_title
    return '12', f'{subject_code.lower()}_tong_hop', f'Chuyên đề tổng hợp {subject_code}'


def extract_reference_template(
    raw_item: dict[str, Any],
    *,
    subject_code: str,
    split_name: str,
    source_exam_code: str,
) -> dict[str, Any] | None:
    raw_question = str(
        raw_item.get('Question')
        or raw_item.get('Câu hỏi')
        or raw_item.get('question')
        or ''
    ).strip()
    if len(raw_question) < 16:
        return None

    source_sha = hashlib.sha256(raw_question.encode('utf-8')).hexdigest()
    without_prefix = QUESTION_PREFIX_RE.sub('', raw_question).strip()
    parts = CHOICE_SPLIT_RE.split(without_prefix)
    stem_only = parts[0].strip() if parts else without_prefix
    stem_only = re.sub(r'\s+', ' ', stem_only)
    if len(stem_only) < 12:
        return None

    raw_explanation = re.sub(
        r'\s+',
        ' ',
        str(
            raw_item.get('Explanation')
            or raw_item.get('Hướng dẫn chấm')
            or raw_item.get('Đáp án')
            or raw_item.get('Trả lời')
            or ''
        ).strip(),
    )
    grade, topic_id, topic_title_vi = classify_grade_and_topic(
        subject_code, stem_only, raw_explanation
    )

    # Ẩn hóa số liệu cụ thể thành <NUM> và cắt ngắn tạo khung cấu trúc tham khảo,
    # đảm bảo KHÔNG bao giờ lưu hay phục vụ nguyên văn đề cũ + 4 phương án A/B/C/D!
    skeleton = NUMBER_TOKEN_RE.sub('<NUM>', stem_only)
    if len(skeleton) > 220:
        skeleton = skeleton[:217].rstrip() + '...'

    # Trích xuất tối đa 8 từ khóa học thuật đặc trưng
    words = [
        w.strip('.,;:?!()[]{}"\'')
        for w in stem_only.lower().split()
        if len(w.strip('.,;:?!()[]{}"\'')) >= 4
    ]
    seen_kw: list[str] = []
    for w in words:
        if w not in seen_kw and not w.isdigit():
            seen_kw.append(w)
        if len(seen_kw) >= 8:
            break

    concept_note = ''
    if raw_explanation:
        sanitized_exp = NUMBER_TOKEN_RE.sub('<NUM>', raw_explanation)
        sanitized_exp = re.sub(
            r'\b(chọn|đáp án)\s+[a-dA-D]\b',
            'xác định mệnh đề đúng',
            sanitized_exp,
            flags=re.IGNORECASE,
        )
        concept_note = sanitized_exp[:240].strip()

    cognitive_hint = (
        'VAN_DUNG_CAO'
        if len(raw_explanation) >= 260 or len(stem_only) >= 240
        else ('VAN_DUNG' if len(raw_explanation) >= 90 else 'THONG_HIEU')
    )

    template_id = f'vnhsge_{subject_code.lower()}_{source_sha[:14]}'
    return {
        'templateId': template_id,
        'subject': subject_code,
        'grade': grade,
        'topic': topic_id,
        'topicTitleVi': topic_title_vi,
        'split': split_name,
        'sourceExamCode': source_exam_code,
        'sourceSha256': source_sha,
        'structuralSkeletonVi': skeleton,
        'conceptSummaryVi': concept_note or f'Khuôn mẫu kiến thức {topic_title_vi} (Khối {grade}).',
        'conceptKeywords': seen_kw,
        'cognitiveHint': cognitive_hint,
        'hasDiagramInSource': bool(str(raw_item.get('Image_Question', '') or '').strip()),
        'neverServeVerbatim': True,
        'isReferenceOnly': True,
        'ingestedAt': datetime.now(timezone.utc).isoformat(),
    }


def ingest_vnhsge_templates(
    store: FirestoreBankStore,
    *,
    raw_dir: Path = DEFAULT_RAW_DIR,
    limit_per_subject: int = 250,
    subject_filter: set[str] | None = None,
    allow_git_clone: bool = True,
    allow_git_pull: bool = False,
    export_seed_jsonl: Path | None = None,
    dry_run: bool = False,
) -> dict[str, Any]:
    json_root = ensure_vnhsge_repository(
        raw_dir,
        allow_git_clone=allow_git_clone,
        allow_git_pull=allow_git_pull,
    )
    seen_hashes: set[str] = set()
    per_subject_counts: dict[str, int] = {}
    staged_docs: list[tuple[str, dict[str, Any]]] = []
    total_files = 0
    total_raw_items = 0

    for split_dir in sorted(json_root.iterdir()):
        if not split_dir.is_dir():
            continue
        split_name = split_dir.name.lower()
        for subj_dir in sorted(split_dir.iterdir()):
            if not subj_dir.is_dir():
                continue
            folder_key = subj_dir.name.lower().replace(' ', '')
            subject_code = FOLDER_TO_SUBJECT_CODE.get(folder_key)
            if not subject_code:
                continue
            if subject_filter and subject_code not in subject_filter:
                continue

            for jf in sorted(subj_dir.glob('*.json')):
                if limit_per_subject > 0 and per_subject_counts.get(subject_code, 0) >= limit_per_subject:
                    break
                total_files += 1
                try:
                    raw_list = json.loads(jf.read_text(encoding='utf-8'))
                except Exception:
                    continue
                if not isinstance(raw_list, list):
                    continue

                exam_code = jf.stem
                for entry in raw_list:
                    if limit_per_subject > 0 and per_subject_counts.get(subject_code, 0) >= limit_per_subject:
                        break
                    if not isinstance(entry, dict):
                        continue
                    total_raw_items += 1
                    tpl = extract_reference_template(
                        entry,
                        subject_code=subject_code,
                        split_name=split_name,
                        source_exam_code=exam_code,
                    )
                    if tpl is None:
                        continue
                    sha = tpl['sourceSha256']
                    if sha in seen_hashes:
                        continue
                    seen_hashes.add(sha)
                    per_subject_counts[subject_code] = per_subject_counts.get(subject_code, 0) + 1
                    staged_docs.append((tpl['templateId'], tpl))

    exported_jsonl_path = ''
    if export_seed_jsonl is not None and staged_docs:
        export_seed_jsonl.parent.mkdir(parents=True, exist_ok=True)
        with export_seed_jsonl.open('w', encoding='utf-8') as f:
            for _, tpl in staged_docs:
                f.write(json.dumps(tpl, ensure_ascii=False) + '\n')
        exported_jsonl_path = str(export_seed_jsonl)

    upserted = 0
    if not dry_run and staged_docs:
        upserted = store.batch_upsert('vnhsge_templates', staged_docs)

    return {
        'collection': 'vnhsge_templates',
        'rawFilesScanned': total_files,
        'rawItemsScanned': total_raw_items,
        'templatesPrepared': len(staged_docs),
        'templatesUpserted': upserted,
        'exportedSeedJsonl': exported_jsonl_path,
        'dryRun': dry_run,
        'cloudFirestoreSynced': store.has_cloud_firestore,
        'perSubjectCounts': per_subject_counts,
    }


def main() -> int:
    parser = argparse.ArgumentParser(
        description='Ingest & distill VNHSGE multi-subject dataset into vnhsge_templates reference bank.'
    )
    parser.add_argument(
        '--raw-dir',
        type=Path,
        default=DEFAULT_RAW_DIR,
        help='Path to local VNHSGE git clone (default: data/research/raw/vnhsge)',
    )
    parser.add_argument(
        '--limit-per-subject',
        type=int,
        default=150,
        help='Max templates per subject (0 = ingest all ~17,054 items)',
    )
    parser.add_argument(
        '--all',
        action='store_true',
        help='Shortcut for --limit-per-subject 0 (sync all ~17,054 items)',
    )
    parser.add_argument(
        '--git-pull',
        action='store_true',
        help='Run git pull --ff-only on existing local VNHSGE clone before scanning',
    )
    parser.add_argument(
        '--export-seed-jsonl',
        type=Path,
        default=None,
        help='Optional path to write anonymized JSONL seed file (keep under gitignored data/research/raw/)',
    )
    parser.add_argument(
        '--subjects',
        type=str,
        default='',
        help='Optional comma-separated subject codes (e.g. TOAN,VAT_LY,LICH_SU,TIENG_ANH)',
    )
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args()

    subj_set = (
        {s.strip().upper() for s in args.subjects.split(',') if s.strip()}
        if args.subjects.strip()
        else None
    )
    effective_limit = 0 if args.all else args.limit_per_subject
    store, session = FirestoreBankStore.from_default_engine()
    try:
        report = ingest_vnhsge_templates(
            store,
            raw_dir=args.raw_dir,
            limit_per_subject=effective_limit,
            subject_filter=subj_set,
            allow_git_pull=args.git_pull,
            export_seed_jsonl=args.export_seed_jsonl,
            dry_run=args.dry_run,
        )
        print(json.dumps(report, ensure_ascii=False, indent=2))
        return 0
    finally:
        session.close()


if __name__ == '__main__':
    raise SystemExit(main())
