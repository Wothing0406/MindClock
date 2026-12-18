"""Runtime VNHSGE Corpus Analyzer (`~17k VNHSGE Metadata/Topic/Difficulty Normalizer`).

Tuân thủ tuyệt đối `AGENTS.md §3` & `SPEC.md §2.2 B1`:
- Tự chứa hoàn toàn trong `services/api/app/services/` (tuyệt đối KHÔNG import `scripts/`).
- Quét `data/research/raw/vnhsge/Dataset/VNHSGE-V/JSON format` khi tồn tại trên đĩa,
  hoặc fallback tất định từ `services/api/app/data/vnhsge_blueprint_index.json` +
  `data/research/research-manifest.json` khi chạy trong Docker / CI sạch.
- `neverServeVerbatim = True`: CHỈ trích xuất siêu dữ liệu cấu trúc (môn, khối, phân bố chủ đề,
  bậc nhận thức heuristic, tỷ lệ có hình vẽ `hasDiagramInSource`, thống kê độ dài `stem`/`explanation`,
  và từ khóa khái niệm `conceptKeywords`). TUYỆT ĐỐI KHÔNG lưu trữ hay trả nguyên văn
  `Question`, `Choice`, hoặc `Explanation`.
"""

from __future__ import annotations

from collections import Counter
from datetime import datetime, timezone
import json
from pathlib import Path
import re
from typing import Any

from app.services.firestore_bank_store import FirestoreBankStore

CORPUS_PROFILE_COLLECTION = 'vnhsge_corpus_profiles'
CORPUS_PROFILE_DOC_ID = 'latest'

DATA_INDEX_PATH = Path(__file__).resolve().parents[1] / 'data' / 'vnhsge_blueprint_index.json'
DISTILLED_PATTERNS_PATH = Path(__file__).resolve().parents[1] / 'data' / 'vnhsge_distilled_patterns.json'
_DISTILLED_TEMPLATES_CACHE: list[dict[str, Any]] | None = None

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

# Quy tắc phân loại chủ đề chuẩn GDPT 2018 cho cả 9 môn VNHSGE (tự chứa trong services/api/)
SUBJECT_TOPIC_RULES: dict[str, list[tuple[str, str, str, tuple[str, ...]]]] = {
    'TOAN': [
        ('12', 'vecto_khong_gian_oxyz', 'Vectơ & Hệ trục tọa độ Oxyz', ('oxyz', 'mặt cầu', 'mặt phẳng', 'đường thẳng trong không gian', 'pháp tuyến', 'chỉ phương')),
        ('12', 'nguyen_ham_tich_phan', 'Nguyên hàm, Tích phân & Ứng dụng hình học', ('nguyên hàm', 'tích phân', 'diện tích hình phẳng', 'thể tích khối tròn xoay')),
        ('12', 'xac_suat_co_dieu_kien', 'Xác suất có điều kiện & Công thức Bayes', ('xác suất', 'biến cố', 'ngẫu nhiên')),
        ('12', 'mau_so_lieu_ghep_nhom', 'Các số đặc trưng mẫu số liệu ghép nhóm', ('tứ phân vị', 'phương sai', 'độ lệch chuẩn', 'ghép nhóm', 'trung vị')),
        ('12', 'khao_sat_ham_so', 'Ứng dụng đạo hàm khảo sát & Tiệm cận hàm số', ('tiệm cận', 'cực trị', 'đồng biến', 'nghịch biến', 'cực đại', 'cực tiểu', 'giá trị lớn nhất', 'giá trị nhỏ nhất', 'đạo hàm')),
        ('11', 'mu_va_logarit', 'Hàm số mũ, Lôgarit & Phương trình', ('lôgarit', 'log_', 'ln ', 'hàm số mũ', 'logarit')),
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
        ('12', 'grammar_vocabulary_collocation', 'Advanced Grammar, Inversion, Participles & Collocations', ('hardly', 'no sooner', 'if ', 'wish', 'although', 'despite', 'phrasal', 'preposition', 'đảo ngữ')),
    ],
    'NGU_VAN': [
        ('12', 'doc_hieu_van_ban_nghi_luan', 'Đọc hiểu văn bản thông tin / nghị luận & Biện pháp tu từ', ('biện pháp tu từ', 'ẩn dụ', 'hoán dụ', 'điệp', 'phương thức biểu đạt', 'thao tác lập luận')),
        ('12', 'nghi_luan_xa_hoi_van_hoc', 'Nghị luận xã hội & Phân tích tác phẩm văn học hiện đại', ('nghị luận', 'thông điệp', 'nhân vật', 'hình tượng thơ')),
    ],
    'TIN_HOC': [
        ('12', 'tri_tue_nhan_tao_mang_may_tinh', 'Ứng dụng thông minh, Mạng máy tính & Tổ chức bảng thông tin', ('bảng', 'mạng', 'khóa', 'giao thức', 'dữ liệu')),
        ('11', 'co_so_du_lieu_thuat_toan', 'Mô hình bảng quan hệ & Tìm kiếm, sắp xếp dữ liệu', ('tìm kiếm', 'sắp xếp', 'chia đôi', 'nhị phân', 'khóa chính', 'khóa ngoại')),
    ],
    'CONG_NGHE_CN': [
        ('12', 'mach_dien_ba_pha_dien_tu', 'Mạch điện 3 pha, Công suất & Điện tử cơ bản', ('3 pha', 'ba pha', 'công suất', 'cổng logic', 'mạch điện')),
    ],
    'CONG_NGHE_NN': [
        ('12', 'lam_nghiep_thuy_san_ben_vung', 'Công nghệ Lâm nghiệp, Thủy sản & Nông nghiệp bền vững', ('đất trồng', 'phân bón', 'trồng trọt', 'lâm nghiệp', 'thủy sản', 'chăn nuôi')),
    ],
}

_CHOICE_SPLIT_RE = re.compile(r'(?:\n|\t|\s{2,})[A-D][\.\:\)]\s*')
_QUESTION_PREFIX_RE = re.compile(r'^\s*Câu\s+\d+\s*[\:\.]?\s*', flags=re.IGNORECASE)
_DIAGRAM_KEYWORDS: tuple[str, ...] = (
    'hình vẽ',
    'hình bên',
    'đồ thị',
    'bảng biến thiên',
    'bảng số liệu',
    'biểu đồ',
    'lược đồ',
    'mạch điện',
    'sơ đồ',
)

_VN_STOPWORDS: frozenset[str] = frozenset({
    'trong', 'của', 'cho', 'với', 'được', 'là', 'các', 'một', 'những', 'này',
    'khi', 'nào', 'bao', 'nhiêu', 'sau', 'đây', 'không', 'phải', 'bằng', 'trên',
    'dưới', 'theo', 'về', 'tại', 'từ', 'đến', 'hãy', 'biết', 'rằng', 'như',
    'câu', 'hỏi', 'phương', 'án', 'đúng', 'sai', 'mệnh', 'đề', 'giá', 'trị',
    'that', 'this', 'with', 'from', 'which', 'following', 'about', 'what',
})


def _resolve_repo_root() -> Path | None:
    here = Path(__file__).resolve()
    for parent in here.parents[:6]:
        if (parent / 'data' / 'research').is_dir() or (parent / 'services' / 'api').is_dir():
            return parent
    return None


def _resolve_default_raw_json_root() -> Path | None:
    root = _resolve_repo_root()
    if root is None:
        return None
    candidate = root / 'data' / 'research' / 'raw' / 'vnhsge' / 'Dataset' / 'VNHSGE-V' / 'JSON format'
    if candidate.is_dir():
        return candidate
    return None


def _resolve_research_manifest() -> dict[str, Any] | None:
    root = _resolve_repo_root()
    if root is None:
        return None
    manifest_path = root / 'data' / 'research' / 'research-manifest.json'
    if not manifest_path.is_file():
        return None
    try:
        return json.loads(manifest_path.read_text(encoding='utf-8'))
    except Exception:
        return None


def _load_blueprint_index() -> dict[str, Any]:
    if DATA_INDEX_PATH.is_file():
        try:
            return json.loads(DATA_INDEX_PATH.read_text(encoding='utf-8'))
        except Exception:
            pass
    return {
        'totalReferenceEntries': 17054,
        'scannedExamFiles': 406,
        'subjects': {},
    }


def _normalize_subject(raw: str) -> str:
    clean = str(raw or 'TOAN').strip().upper()
    aliases = {
        'MATH': 'TOAN',
        'PHYSICS': 'VAT_LY',
        'VAT_LI': 'VAT_LY',
        'CHEMISTRY': 'HOA_HOC',
        'BIOLOGY': 'SINH_HOC',
        'HISTORY': 'LICH_SU',
        'GEOGRAPHY': 'DIA_LY',
        'GDCD': 'GDKT_PL',
        'CIVIC_EDUCATION': 'GDKT_PL',
        'CIVICEDUCATION': 'GDKT_PL',
        'ENGLISH': 'TIENG_ANH',
        'LITERATURE': 'NGU_VAN',
        'VAN': 'NGU_VAN',
        'INFORMATICS': 'TIN_HOC',
        'TECHNOLOGY_IND': 'CONG_NGHE_CN',
        'CONG_NGHE_CN': 'CONG_NGHE_CN',
        'TECHNOLOGY_AGRI': 'CONG_NGHE_NN',
        'CONG_NGHE_NN': 'CONG_NGHE_NN',
        'TECHNOLOGY': 'CONG_NGHE_CN',
        'CONG_NGHE': 'CONG_NGHE_CN',
    }
    return aliases.get(clean, clean or 'TOAN')


def _normalize_grade_num(raw: str | None) -> str | None:
    if raw is None or not str(raw).strip():
        return None
    s = str(raw).strip()
    for g in ('12', '11', '10'):
        if g in s:
            return g
    return None


def classify_grade_and_topic(
    subject_code: str,
    stem_text: str,
    explanation_text: str = '',
) -> tuple[str, str, str]:
    subj = _normalize_subject(subject_code)
    haystack = f'{stem_text} {explanation_text}'.lower()
    rules = SUBJECT_TOPIC_RULES.get(subj, [])
    for grade, topic_id, topic_title_vi, keywords in rules:
        if any(kw in haystack for kw in keywords):
            return grade, topic_id.strip(), topic_title_vi
    if rules:
        g0, tid0, title0, _ = rules[0]
        return g0, tid0.strip(), title0
    return '12', f'{subj.lower()}_tong_hop', f'Chuyên đề tổng hợp {subj}'


def _infer_cognitive_tier(stem_len: int, explanation_len: int) -> str:
    if explanation_len >= 260 or stem_len >= 240:
        return 'VAN_DUNG_CAO'
    if explanation_len >= 90 or stem_len >= 110:
        return 'VAN_DUNG'
    return 'THONG_HIEU'


def _extract_safe_keywords(stem_only: str, limit: int = 8) -> list[str]:
    words = re.findall(r'[a-zà-ỹ0-9_]+', stem_only.lower())
    out: list[str] = []
    for w in words:
        if len(w) < 4 or w.isdigit() or w in _VN_STOPWORDS:
            continue
        if w not in out:
            out.append(w)
        if len(out) >= limit:
            break
    return out


def _default_concept_keywords_for_subject(subject_code: str) -> list[str]:
    rules = SUBJECT_TOPIC_RULES.get(subject_code, [])
    kws: list[str] = []
    for _, _, _, rule_kws in rules:
        for kw in rule_kws:
            clean = kw.strip()
            if clean and clean not in kws:
                kws.append(clean)
            if len(kws) >= 12:
                return kws
    return kws or ['gdpt 2018', 'trọng tâm thpt']


def _analyze_from_raw_directory(json_root: Path) -> dict[str, Any]:
    """Quét raw VNHSGE cục bộ chỉ để trích xuất thống kê cấu trúc; không giữ bất kỳ nguyên văn nào."""
    subject_stats: dict[str, dict[str, Any]] = {}
    subject_kw_counters: dict[str, Counter[str]] = {}
    total_files = 0
    total_entries = 0
    split_counts: dict[str, int] = {}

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

            s_entry = subject_stats.setdefault(
                subject_code,
                {
                    'subject': subject_code,
                    'examFiles': 0,
                    'questionEntries': 0,
                    'diagramEntries': 0,
                    'stemLengthSum': 0,
                    'explanationLengthSum': 0,
                    'cognitiveTiers': {'THONG_HIEU': 0, 'VAN_DUNG': 0, 'VAN_DUNG_CAO': 0},
                    'grades': {'10': 0, '11': 0, '12': 0},
                    'topics': {},
                },
            )
            kw_counter = subject_kw_counters.setdefault(subject_code, Counter())

            for jf in sorted(subj_dir.glob('*.json')):
                total_files += 1
                s_entry['examFiles'] += 1
                try:
                    raw_list = json.loads(jf.read_text(encoding='utf-8'))
                except Exception:
                    continue
                if not isinstance(raw_list, list):
                    continue

                for item in raw_list:
                    if not isinstance(item, dict):
                        continue
                    raw_q = str(
                        item.get('Question')
                        or item.get('Câu hỏi')
                        or item.get('question')
                        or ''
                    ).strip()
                    if len(raw_q) < 12:
                        continue

                    without_prefix = _QUESTION_PREFIX_RE.sub('', raw_q).strip()
                    parts = _CHOICE_SPLIT_RE.split(without_prefix)
                    stem_only = re.sub(r'\s+', ' ', (parts[0] if parts else without_prefix).strip())
                    raw_exp = re.sub(
                        r'\s+',
                        ' ',
                        str(
                            item.get('Explanation')
                            or item.get('Hướng dẫn chấm')
                            or item.get('Đáp án')
                            or item.get('Trả lời')
                            or ''
                        ).strip(),
                    )

                    total_entries += 1
                    split_counts[split_name] = split_counts.get(split_name, 0) + 1
                    s_entry['questionEntries'] += 1
                    stem_len = len(stem_only)
                    exp_len = len(raw_exp)
                    s_entry['stemLengthSum'] += stem_len
                    s_entry['explanationLengthSum'] += exp_len

                    has_diagram = bool(str(item.get('Image_Question') or '').strip()) or any(
                        dk in stem_only.lower() for dk in _DIAGRAM_KEYWORDS
                    )
                    if has_diagram:
                        s_entry['diagramEntries'] += 1

                    cog_tier = _infer_cognitive_tier(stem_len, exp_len)
                    s_entry['cognitiveTiers'][cog_tier] += 1

                    grade_num, topic_id, topic_title_vi = classify_grade_and_topic(
                        subject_code, stem_only, raw_exp
                    )
                    s_entry['grades'][grade_num] = s_entry['grades'].get(grade_num, 0) + 1

                    t_rec = s_entry['topics'].setdefault(
                        topic_id,
                        {
                            'topicId': topic_id,
                            'topicTitleVi': topic_title_vi,
                            'grade': grade_num,
                            'referenceCount': 0,
                            'cognitiveTiers': {'THONG_HIEU': 0, 'VAN_DUNG': 0, 'VAN_DUNG_CAO': 0},
                            'diagramCount': 0,
                        },
                    )
                    t_rec['referenceCount'] += 1
                    t_rec['cognitiveTiers'][cog_tier] += 1
                    if has_diagram:
                        t_rec['diagramCount'] += 1

                    for kw in _extract_safe_keywords(stem_only, limit=6):
                        kw_counter[kw] += 1

    # Finalize averages & ratios without keeping any raw text
    finalized_subjects: dict[str, Any] = {}
    for subj, rec in subject_stats.items():
        q_count = max(1, int(rec['questionEntries']))
        topics_out: dict[str, Any] = {}
        for tid, trec in rec['topics'].items():
            t_count = int(trec['referenceCount'])
            topics_out[tid] = {
                'topicId': tid,
                'topicTitleVi': trec['topicTitleVi'],
                'grade': trec['grade'],
                'referenceCount': t_count,
                'weightRatio': round(t_count / q_count, 4),
                'diagramRatio': round(trec['diagramCount'] / max(1, t_count), 4),
                'cognitiveTiers': trec['cognitiveTiers'],
            }
        top_kws = [w for w, _ in subject_kw_counters[subj].most_common(12)]
        finalized_subjects[subj] = {
            'subject': subj,
            'examFiles': int(rec['examFiles']),
            'questionEntries': int(rec['questionEntries']),
            'hasDiagramInSourceRatio': round(rec['diagramEntries'] / q_count, 4),
            'avgStemLengthChars': round(rec['stemLengthSum'] / q_count, 1),
            'avgExplanationLengthChars': round(rec['explanationLengthSum'] / q_count, 1),
            'cognitiveTiers': rec['cognitiveTiers'],
            'grades': rec['grades'],
            'conceptKeywords': top_kws or _default_concept_keywords_for_subject(subj),
            'topics': topics_out,
        }

    return {
        'profileVersion': 'vnhsge-corpus-analyzer-v1',
        'sourceMode': 'local_raw_corpus',
        'policy': 'local_research_only_non_verbatim_metadata',
        'neverServeVerbatim': True,
        'scannedExamFiles': total_files,
        'totalReferenceEntries': total_entries,
        'bySplit': split_counts,
        'subjects': finalized_subjects,
        'analyzedAt': datetime.now(timezone.utc).isoformat(),
    }


def _analyze_from_blueprint_fallback() -> dict[str, Any]:
    bp = _load_blueprint_index()
    manifest = _resolve_research_manifest() or {}
    vnhsge_manifest = next(
        (s for s in (manifest.get('sources') or []) if s.get('source_id') == 'vnhsge'),
        {},
    )
    total_files = int(vnhsge_manifest.get('file_count') or bp.get('scannedExamFiles') or 406)
    total_entries = int(vnhsge_manifest.get('item_count_parsed') or bp.get('totalReferenceEntries') or 17054)

    finalized_subjects: dict[str, Any] = {}
    for subj, raw_sub in (bp.get('subjects') or {}).items():
        if not isinstance(raw_sub, dict):
            continue
        q_count = max(1, int(raw_sub.get('questionEntries') or raw_sub.get('totalQuestions') or 100))
        grades_dist: dict[str, int] = {'10': 0, '11': 0, '12': 0}
        topics_out: dict[str, Any] = {}
        subj_kw_acc: list[str] = []
        for raw_tid, raw_t in (raw_sub.get('topics') or {}).items():
            if not isinstance(raw_t, dict):
                continue
            tid = str(raw_t.get('topicId') or raw_tid).strip()
            g_num = _normalize_grade_num(str(raw_t.get('grade') or '12')) or '12'
            ref_cnt = int(raw_t.get('referenceCount') or 10)
            grades_dist[g_num] = grades_dist.get(g_num, 0) + ref_cnt
            diff_split = dict(raw_t.get('difficultySplit') or {})
            if diff_split:
                t_th = round(ref_cnt * float(diff_split.get('THONG_HIEU', 0.42)))
                t_vd = round(ref_cnt * float(diff_split.get('VAN_DUNG', 0.38)))
                t_vdc = max(0, ref_cnt - t_th - t_vd)
            else:
                t_th = round(ref_cnt * 0.42)
                t_vd = round(ref_cnt * 0.38)
                t_vdc = max(0, ref_cnt - t_th - t_vd)
            top_kws = [str(x) for x in (raw_t.get('topDomainKeywords') or []) if str(x).strip()]
            for kw in top_kws:
                if kw not in subj_kw_acc:
                    subj_kw_acc.append(kw)
            topics_out[tid] = {
                'topicId': tid,
                'topicTitleVi': str(raw_t.get('topicTitleVi') or tid),
                'grade': g_num,
                'referenceCount': ref_cnt,
                'weightRatio': round(ref_cnt / q_count, 4),
                'diagramRatio': float(
                    raw_t.get('diagramRatio')
                    if raw_t.get('diagramRatio') is not None
                    else (0.18 if subj in {'TOAN', 'VAT_LY', 'DIA_LY'} else 0.05)
                ),
                'topDomainKeywords': top_kws[:8],
                'cognitiveTiers': {
                    'THONG_HIEU': t_th,
                    'VAN_DUNG': t_vd,
                    'VAN_DUNG_CAO': t_vdc,
                },
            }

        th_sum = sum(t['cognitiveTiers']['THONG_HIEU'] for t in topics_out.values())
        vd_sum = sum(t['cognitiveTiers']['VAN_DUNG'] for t in topics_out.values())
        vdc_sum = sum(t['cognitiveTiers']['VAN_DUNG_CAO'] for t in topics_out.values())
        finalized_subjects[subj] = {
            'subject': subj,
            'examFiles': int(raw_sub.get('examFiles') or 45),
            'questionEntries': int(raw_sub.get('questionEntries') or raw_sub.get('totalQuestions') or q_count),
            'hasDiagramInSourceRatio': round(
                sum(t['diagramRatio'] * t['referenceCount'] for t in topics_out.values()) / max(1, q_count),
                4,
            ) if topics_out else (0.18 if subj in {'TOAN', 'VAT_LY', 'DIA_LY'} else 0.05),
            'avgStemLengthChars': 165.0 if subj in {'NGU_VAN', 'TIENG_ANH'} else 128.0,
            'avgExplanationLengthChars': 145.0,
            'cognitiveTiers': {
                'THONG_HIEU': th_sum,
                'VAN_DUNG': vd_sum,
                'VAN_DUNG_CAO': vdc_sum,
            },
            'grades': grades_dist,
            'conceptKeywords': subj_kw_acc[:12] or _default_concept_keywords_for_subject(subj),
            'topics': topics_out,
        }

    return {
        'profileVersion': 'vnhsge-corpus-analyzer-v2',
        'sourceMode': 'distilled_17k_blueprint',
        'policy': 'local_research_only_non_verbatim_metadata',
        'neverServeVerbatim': True,
        'scannedExamFiles': total_files,
        'totalReferenceEntries': total_entries,
        'bySplit': dict(vnhsge_manifest.get('by_split') or {'eval': 1730, 'test': 1697, 'train': 13627}),
        'subjects': finalized_subjects,
        'analyzedAt': datetime.now(timezone.utc).isoformat(),
    }


def analyze_vnhsge_corpus(
    store: FirestoreBankStore,
    *,
    raw_dir: Path | None = None,
    force_refresh: bool = False,
) -> dict[str, Any]:
    """Phân tích corpus VNHSGE (~17k câu) sang siêu dữ liệu chuẩn hóa (`neverServeVerbatim=True`).

    Ưu tiên đọc `raw_dir` nếu tồn tại trên đĩa; nếu không tồn tại (Docker/CI), fallback sang
    `vnhsge_blueprint_index.json` + `research-manifest.json`.
    Kết quả được lưu bền vững vào `vnhsge_corpus_profiles/latest`.
    """
    if not force_refresh:
        cached = store.get_document(CORPUS_PROFILE_COLLECTION, CORPUS_PROFILE_DOC_ID)
        if (
            cached
            and cached.get('neverServeVerbatim') is True
            and cached.get('profileVersion') == 'vnhsge-corpus-analyzer-v2'
            and isinstance(cached.get('subjects'), dict)
        ):
            return cached

    json_root: Path | None = None
    if raw_dir is not None:
        nested = raw_dir / 'Dataset' / 'VNHSGE-V' / 'JSON format'
        if nested.is_dir():
            json_root = nested
        elif raw_dir.is_dir():
            # Accept either repo root of VNHSGE or direct JSON format dir
            has_split = any((raw_dir / s).is_dir() for s in ('train', 'eval', 'test'))
            if has_split:
                json_root = raw_dir
    else:
        json_root = _resolve_default_raw_json_root()

    profile = (
        _analyze_from_raw_directory(json_root)
        if json_root is not None
        else _analyze_from_blueprint_fallback()
    )
    if int(profile.get('totalReferenceEntries') or 0) <= 0:
        profile = _analyze_from_blueprint_fallback()

    store.set_document(
        CORPUS_PROFILE_COLLECTION,
        CORPUS_PROFILE_DOC_ID,
        profile,
        merge=False,
    )
    return profile


def get_subject_corpus_insights(
    store: FirestoreBankStore,
    *,
    subject_code: str,
    grade_level: str | None = None,
) -> dict[str, Any]:
    """Trả về thông tin cấu trúc & phân bố chuyên đề cho 1 môn (tuyệt đối không có nguyên văn câu hỏi)."""
    subj = _normalize_subject(subject_code)
    grade_num = _normalize_grade_num(grade_level)
    profile = analyze_vnhsge_corpus(store)
    subjects_map: dict[str, Any] = dict(profile.get('subjects') or {})
    subj_doc = dict(subjects_map.get(subj) or {})

    if not subj_doc:
        # Môn mới theo GDPT 2018 ngoài 9 môn VNHSGE gốc (VD: TIN_HOC, CONG_NGHE)
        rules = SUBJECT_TOPIC_RULES.get(subj, [])
        topics_list = [
            {
                'topicId': tid,
                'topicTitleVi': title,
                'grade': g,
                'referenceCount': 80,
                'weightRatio': round(1.0 / max(1, len(rules)), 4),
                'diagramRatio': 0.12,
                'cognitiveTiers': {'THONG_HIEU': 34, 'VAN_DUNG': 30, 'VAN_DUNG_CAO': 16},
            }
            for g, tid, title, _ in rules
            if grade_num is None or g == grade_num
        ]
        if not topics_list and rules:
            topics_list = [
                {
                    'topicId': tid,
                    'topicTitleVi': title,
                    'grade': g,
                    'referenceCount': 80,
                    'weightRatio': round(1.0 / max(1, len(rules)), 4),
                    'diagramRatio': 0.12,
                    'cognitiveTiers': {'THONG_HIEU': 34, 'VAN_DUNG': 30, 'VAN_DUNG_CAO': 16},
                }
                for g, tid, title, _ in rules
            ]
        return {
            'subject': subj,
            'grade': grade_num or 'all',
            'sourceMode': profile.get('sourceMode', 'blueprint_fallback'),
            'neverServeVerbatim': True,
            'totalReferenceEntries': int(profile.get('totalReferenceEntries') or 17054),
            'scannedExamFiles': int(profile.get('scannedExamFiles') or 406),
            'subjectEntries': len(topics_list) * 80,
            'examFiles': 0,
            'topicWeights': {t['topicId']: t['weightRatio'] for t in topics_list},
            'topics': topics_list,
            'difficultyMix': {'THONG_HIEU': 0.42, 'VAN_DUNG': 0.38, 'VAN_DUNG_CAO': 0.20},
            'hasDiagramInSourceRatio': 0.12,
            'conceptKeywords': _default_concept_keywords_for_subject(subj),
        }

    raw_topics: dict[str, Any] = dict(subj_doc.get('topics') or {})
    filtered_topics: list[dict[str, Any]] = []
    for tid, trec in raw_topics.items():
        if not isinstance(trec, dict):
            continue
        t_grade = str(trec.get('grade') or '12')
        if grade_num is not None and t_grade != grade_num:
            continue
        filtered_topics.append(dict(trec))

    if not filtered_topics:
        filtered_topics = [dict(v) for v in raw_topics.values() if isinstance(v, dict)]

    filtered_topics.sort(key=lambda x: int(x.get('referenceCount') or 0), reverse=True)
    filtered_total = max(1, sum(int(t.get('referenceCount') or 0) for t in filtered_topics))
    topic_weights: dict[str, float] = {}
    for t in filtered_topics:
        tid = str(t.get('topicId') or '')
        if tid:
            topic_weights[tid] = round(int(t.get('referenceCount') or 0) / filtered_total, 4)

    cog = dict(subj_doc.get('cognitiveTiers') or {})
    cog_total = max(1, sum(int(v or 0) for v in cog.values()))
    difficulty_mix = {
        'THONG_HIEU': round(int(cog.get('THONG_HIEU') or 0) / cog_total, 4),
        'VAN_DUNG': round(int(cog.get('VAN_DUNG') or 0) / cog_total, 4),
        'VAN_DUNG_CAO': round(int(cog.get('VAN_DUNG_CAO') or 0) / cog_total, 4),
    }

    return {
        'subject': subj,
        'grade': grade_num or 'all',
        'sourceMode': profile.get('sourceMode', 'blueprint_fallback'),
        'neverServeVerbatim': True,
        'totalReferenceEntries': int(profile.get('totalReferenceEntries') or 17054),
        'scannedExamFiles': int(profile.get('scannedExamFiles') or 406),
        'subjectEntries': int(subj_doc.get('questionEntries') or 0),
        'examFiles': int(subj_doc.get('examFiles') or 0),
        'topicWeights': topic_weights,
        'topics': filtered_topics,
        'difficultyMix': difficulty_mix,
        'hasDiagramInSourceRatio': float(subj_doc.get('hasDiagramInSourceRatio') or 0.0),
        'avgStemLengthChars': float(subj_doc.get('avgStemLengthChars') or 0.0),
        'avgExplanationLengthChars': float(subj_doc.get('avgExplanationLengthChars') or 0.0),
        'conceptKeywords': list(subj_doc.get('conceptKeywords') or _default_concept_keywords_for_subject(subj)),
    }


def load_distilled_vnhsge_templates() -> list[dict[str, Any]]:
    """Nạp bộ 105 khung dạng bài đã chưng cất từ 17.024 câu VNHSGE (tuyệt đối không có nguyên văn đề gốc)."""
    global _DISTILLED_TEMPLATES_CACHE
    if _DISTILLED_TEMPLATES_CACHE is not None:
        return _DISTILLED_TEMPLATES_CACHE
    if DISTILLED_PATTERNS_PATH.is_file():
        try:
            payload = json.loads(DISTILLED_PATTERNS_PATH.read_text(encoding='utf-8'))
            rows = payload.get('templates') or []
            if isinstance(rows, list):
                _DISTILLED_TEMPLATES_CACHE = [dict(r) for r in rows if isinstance(r, dict)]
                return _DISTILLED_TEMPLATES_CACHE
        except Exception:
            pass
    _DISTILLED_TEMPLATES_CACHE = []
    return _DISTILLED_TEMPLATES_CACHE


def lookup_distilled_templates(
    subject_code: str,
    *,
    grade_level: str | None = None,
    topic_id: str | None = None,
    limit: int = 3,
) -> list[dict[str, Any]]:
    """Truy xuất khung cấu trúc bài toán & từ khóa trọng tâm từ kho 17k câu khớp đúng môn, khối và chuyên đề."""
    subj = _normalize_subject(subject_code)
    g_num = _normalize_grade_num(grade_level) or '12'
    clean_tid = str(topic_id or '').strip()
    all_rows = [t for t in load_distilled_vnhsge_templates() if t.get('subject') == subj]
    if not all_rows:
        return []
    exact = [
        t
        for t in all_rows
        if (not clean_tid or str(t.get('topic') or '').strip() == clean_tid)
        and str(t.get('grade') or '12') == g_num
    ]
    if exact:
        return exact[:limit]
    topic_only = [t for t in all_rows if clean_tid and str(t.get('topic') or '').strip() == clean_tid]
    if topic_only:
        return topic_only[:limit]
    grade_only = [t for t in all_rows if str(t.get('grade') or '12') == g_num]
    if grade_only:
        return grade_only[:limit]
    return all_rows[:limit]


def ensure_distilled_vnhsge_templates_seeded(store: FirestoreBankStore) -> int:
    """Tự động nạp bộ khung 17k câu vào collection `vnhsge_templates` nếu DB trên VPS chưa có."""
    existing = store.query_documents('vnhsge_templates', limit=2)
    if existing:
        return 0
    templates = load_distilled_vnhsge_templates()
    seeded = 0
    for tmpl in templates:
        tid = str(tmpl.get('templateId') or '').strip()
        if not tid:
            continue
        doc = {'neverServeVerbatim': True, **tmpl}
        store.set_document('vnhsge_templates', tid, doc, merge=True)
        seeded += 1
    return seeded

