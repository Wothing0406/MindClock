"""Service tự động cập nhật Phân phối chương trình hàng ngày (`curriculum_pacing/latest`)
và Ma trận xu hướng đề thi THPT theo năm (`exam_blueprints/{target_exam_year}`).

Tính năng cốt lõi (`T136 §2`):
1. Tính động năm học (`academicYear`) và năm thi mục tiêu:
   `target_exam_year = N + 1` nếu `month >= 9`, ngược lại `N`.
2. Tính động tuần học thực tế (`schoolWeek`, từ `1..37`) dựa trên mốc khai giảng `05/09`.
3. Job hàng ngày (`00:00`): gọi `gemini-3.5-flash` bật **Google Search Grounding** (`tools=[{"google_search": {}}]`)
   để đối chiếu phân phối chương trình thực tế của cả 3 khối `10, 11, 12` cho đầy đủ các môn THPT,
   lưu vào `curriculum_pacing/latest` (chia rõ `studiedTopics`, `currentTopics`, `upcomingTopics`).
4. Job xu hướng theo năm: dùng Google Search Grounding tìm cấu trúc đề minh họa QĐ 764/QĐ-BGDĐT và
   bối cảnh số liệu thực tế của năm hiện tại, lưu vào `exam_blueprints/{target_exam_year}`.
"""

from __future__ import annotations

import argparse
from datetime import date, datetime, timezone
import json
import logging
from pathlib import Path
import sys
from typing import Any

import httpx

ROOT = Path(__file__).resolve().parents[1]
API_DIR = ROOT / 'services' / 'api'
if str(API_DIR) not in sys.path:
    sys.path.insert(0, str(API_DIR))

from app.config import Settings, get_settings  # noqa: E402
from app.services.firestore_bank_store import FirestoreBankStore  # noqa: E402
from app.services.gemini_service import _extract_candidate_text, _parse_json_object  # noqa: E402

logger = logging.getLogger(__name__)

# Khung phân phối chương trình chuẩn 35 tuần GDPT 2018 cho đầy đủ 3 khối (10, 11, 12) & 11 môn THPT:
# Mỗi tuple = (topic_id, title_vi, start_week, end_week)
GDPT2018_35WEEK_CURRICULUM: dict[str, dict[str, list[tuple[str, str, int, int]]]] = {
    '12': {
        'TOAN': [
            ('khao_sat_ham_so', 'Ứng dụng đạo hàm khảo sát hàm số & Bài toán tối ưu thực tế', 1, 9),
            ('vecto_khong_gian_oxyz', 'Vectơ và hệ trục tọa độ trong không gian Oxyz', 10, 15),
            ('mau_so_lieu_ghep_nhom', 'Các số đặc trưng đo mức độ phân tán mẫu số liệu ghép nhóm', 15, 18),
            ('nguyen_ham_tich_phan', 'Nguyên hàm, Tích phân & Ứng dụng hình học - chuyển động', 19, 25),
            ('phuong_trinh_mp_dt_mc_oxyz', 'Phương trình Mặt phẳng, Đường thẳng & Mặt cầu trong Oxyz', 25, 31),
            ('xac_suat_co_dieu_kien', 'Xác suất có điều kiện & Công thức Bayes', 31, 35),
        ],
        'VAT_LY': [
            ('vat_ly_nhiet', 'Vật lí nhiệt, Nội năng & Nhiệt lượng chuyển thể', 1, 8),
            ('khi_ly_tuong', 'Mô hình động học phân tử & Phương trình trạng thái Khí lý tưởng', 9, 14),
            ('tu_truong_cam_ung', 'Từ trường, Lực từ & Cảm ứng điện từ Faraday', 14, 24),
            ('vat_ly_hat_nhan', 'Vật lí hạt nhân, Độ hụt khối & Định luật phóng xạ', 25, 35),
        ],
        'HOA_HOC': [
            ('este_lipid', 'Ester – Lipid, Xà phòng & Chất giặt rửa', 1, 6),
            ('carbohydrate', 'Carbohydrate (Glucose, Fructose, Saccharose, Tinh bột, Cellulose)', 7, 11),
            ('amine_amino_protein', 'Hợp chất chứa Nitrogen (Amine, Amino acid, Peptide, Protein)', 12, 16),
            ('polymer', 'Polymer & Vật liệu polymer tổng hợp', 16, 19),
            ('dien_hoa_kim_loai', 'Pin điện – Điện phân & Đại cương Kim loại chuyển tiếp', 20, 35),
        ],
        'SINH_HOC': [
            ('di_truyen_phan_tu', 'Cơ chế di truyền và biến dị cấp phân tử – tế bào (DNA, Operon Lac)', 1, 9),
            ('quy_luat_di_truyen_quan_the', 'Quy luật di truyền, Di truyền quần thể & Di truyền học người', 10, 18),
            ('tien_hoa_sinh_thai', 'Bằng chứng – Cơ chế Tiến hóa & Sinh thái học phục hồi', 19, 35),
        ],
        'TIN_HOC': [
            ('tri_tue_nhan_tao_mang', 'Trí tuệ nhân tạo (AI) trong đời sống & Giao thức mạng máy tính', 1, 9),
            ('html_css_web', 'Ngôn ngữ đánh dấu siêu văn bản HTML & Định dạng CSS', 10, 18),
            ('khoa_hoc_du_lieu_csdl', 'Khoa học dữ liệu / Cơ sở dữ liệu quan hệ SQL & Bảo mật', 19, 35),
        ],
        'CONG_NGHE_CN': [
            ('ky_thuat_dien_ba_pha', 'Hệ thống điện quốc gia, Mạch điện xoay chiều ba pha & Máy biến áp', 1, 14),
            ('dien_tu_so_vi_dieu_khien', 'Điện tử tương tự, Cổng logic số & Hệ thống nhúng tự động', 15, 35),
        ],
        'CONG_NGHE_NN': [
            ('lam_nghiep_ben_vung', 'Vai trò lâm nghiệp, Sinh trưởng rừng & Bảo vệ phục hồi tài nguyên rừng', 1, 18),
            ('thuy_san_cong_nghe_cao', 'Môi trường nuôi thủy sản, Công nghệ Biofloc/RAS & Bảo vệ nguồn lợi thủy sản', 19, 35),
        ],
        'LICH_SU': [
            ('the_gioi_trong_va_sau_chien_tranh_lanh', 'Liên hợp quốc & Trật tự thế giới trong và sau Chiến tranh lạnh', 1, 6),
            ('asean_hoi_nhap', 'ASEAN: Những chặng đường lịch sử & Cộng đồng ASEAN', 7, 11),
            ('cach_mang_thang_tam_khang_chien', 'Cách mạng tháng Tám 1945 & Chiến tranh giải phóng dân tộc 1945–1975', 12, 21),
            ('cong_cuoc_doi_moi_ngoai_giao', 'Công cuộc Đổi mới từ 1986, Chủ quyền Biển Đông & Ngoại giao Việt Nam', 22, 35),
        ],
        'DIA_LY': [
            ('dia_ly_tu_nhien_viet_nam', 'Địa lí tự nhiên Việt Nam & Ứng phó biến đổi khí hậu', 1, 8),
            ('dia_ly_dan_cu_nganh_kinh_te', 'Địa lí dân cư, Nông – Lâm – Thủy sản, Công nghiệp & Dịch vụ', 9, 21),
            ('dia_ly_cac_vung_kinh_te', 'Sự phân hóa lãnh thổ & Phát triển bền vững các vùng kinh tế', 22, 35),
        ],
        'GDKT_PL': [
            ('tang_truong_hoi_nhap_bao_hiem', 'Tăng trưởng – Phát triển kinh tế, Hội nhập kinh tế quốc tế & Bảo hiểm', 1, 13),
            ('quyen_nghia_vu_cong_dan_phap_luat', 'Quyền và nghĩa vụ công dân trong Kinh doanh, An sinh & Luật quốc tế', 14, 35),
        ],
        'TIENG_ANH': [
            ('announcement_leaflet_cloze', 'Life Stories, Multicultural World & Green Living (Leaflet/Announcement Cloze)', 1, 11),
            ('sentence_paragraph_arrangement', 'Urbanisation & The World of Work (Dialogue/Letter/Paragraph Arrangement)', 12, 20),
            ('reading_comprehension_inference', 'Artificial Intelligence, Media & Lifelong Learning (Extended Reading)', 21, 35),
        ],
        'NGU_VAN': [
            ('doc_hieu_van_ban_nghi_luan', 'Đọc hiểu văn bản thông tin, nghị luận hiện đại & Biện pháp tu từ', 1, 18),
            ('nghi_luan_xa_hoi_van_hoc', 'Nghị luận xã hội góc nhìn người trẻ & So sánh tác phẩm văn học', 19, 35),
        ],
    },
    '11': {
        'TOAN': [
            ('luong_giac', 'Hàm số lượng giác & Phương trình lượng giác', 1, 7),
            ('day_so_cap_so', 'Dãy số, Cấp số cộng & Cấp số nhân', 8, 12),
            ('gioi_han_lien_tuc', 'Giới hạn dãy số, hàm số & Hàm số liên tục', 12, 16),
            ('hinh_khong_gian_quan_he', 'Quan hệ song song trong không gian & Phép chiếu song song', 14, 19),
            ('mu_va_logarit', 'Hàm số mũ và hàm số lôgarit', 20, 26),
            ('dao_ham_quan_he_vuong_goc', 'Đạo hàm, Quan hệ vuông góc không gian & Xác suất độc lập', 27, 35),
        ],
        'VAT_LY': [
            ('dao_dong_co', 'Dao động điều hòa, Con lắc & Cộng hưởng cơ', 1, 9),
            ('song_co_anh_sang', 'Sóng cơ, Sóng điện từ & Giao thoa khe Young', 10, 18),
            ('dien_truong_mach_dien', 'Điện trường, Tụ điện & Mạch điện một chiều', 19, 35),
        ],
        'HOA_HOC': [
            ('can_bang_hoa_hoc_ph', 'Cân bằng hóa học, Thuyết Brønsted–Lowry, pH & Hợp chất Nitrogen-Sulfur', 1, 15),
            ('dan_xuat_hydrocarbon', 'Đại cương hữu cơ, Hydrocarbon, Dẫn xuất Halogen, Alcohol & Carbonyl', 16, 35),
        ],
        'SINH_HOC': [
            ('trao_doi_chat_cam_ung', 'Trao đổi chất – chuyển hóa năng lượng & Cảm ứng ở sinh vật', 1, 20),
            ('sinh_truong_sinh_san', 'Sinh trưởng, Phát triển & Sinh sản ở thực vật và động vật', 21, 35),
        ],
        'TIN_HOC': [
            ('he_quan_tri_csdl', 'Hệ điều hành, Phần mềm nguồn mở & Cơ sở dữ liệu quan hệ SQL', 1, 18),
            ('thuat_toan_python_nang_cao', 'Chỉnh sửa ảnh/video & Thiết kế thuật toán tìm kiếm – sắp xếp', 19, 35),
        ],
        'CONG_NGHE_CN': [
            ('co_khi_che_tao', 'Vật liệu cơ khí, Gia công cơ khí & Tự động hóa sản xuất', 1, 18),
            ('dong_co_dot_trong_o_to', 'Nguyên lý động cơ đốt trong & Hệ thống truyền lực ô tô', 19, 35),
        ],
        'CONG_NGHE_NN': [
            ('cong_nghe_giong_chan_nuoi', 'Chọn giống vật nuôi, Dinh dưỡng thức ăn & Phòng trị bệnh chăn nuôi', 1, 18),
            ('chan_nuoi_cong_nghe_cao', 'Chăn nuôi thông minh, Tự động hóa chuồng trại & Xử lý chất thải Biogas', 19, 35),
        ],
        'LICH_SU': [
            ('cach_mang_tu_san_cnxh', 'Cách mạng tư sản & Sự phát triển của Chủ nghĩa xã hội', 1, 14),
            ('chu_nghia_xa_hoi_khang_chien_chong_ngoai_xam', 'Chiến tranh bảo vệ Tổ quốc & Cải cách lớn trong lịch sử Việt Nam', 15, 35),
        ],
        'DIA_LY': [
            ('toan_cau_hoa_khu_vuc', 'Toàn cầu hóa, Khu vực hóa & Địa lí khu vực Đông Nam Á – Tây Nam Á', 1, 16),
            ('dia_ly_khu_vuc_the_gioi', 'Địa lí kinh tế Hoa Kỳ, EU, Liên bang Nga, Nhật Bản & Trung Quốc', 17, 35),
        ],
        'GDKT_PL': [
            ('canh_tranh_cung_cau_lam_phat', 'Cạnh tranh, Cung – Cầu, Lạm phát, Thất nghiệp & Thị trường lao động', 1, 17),
            ('quyen_dan_chu_tu_do_co_ban', 'Đạo đức kinh doanh, Quyền bình đẳng & Các quyền tự do cơ bản của công dân', 18, 35),
        ],
        'TIENG_ANH': [
            ('grammar_vocabulary_collocation', 'Long & Healthy Life, Generation Gap & Cities of the Future', 1, 17),
            ('reading_comprehension_inference', 'ASEAN & Vietnam, Global Warming, World Heritage & Independent Learners', 18, 35),
        ],
        'NGU_VAN': [
            ('doc_hieu_van_ban_nghi_luan', 'Truyện ngắn hiện đại, Thơ tượng trưng & Văn bản thông tin', 1, 18),
            ('nghi_luan_xa_hoi_van_hoc', 'Bi kịch, Tùy bút – Tản văn & Nghị luận về một vấn đề xã hội', 19, 35),
        ],
    },
    '10': {
        'TOAN': [
            ('menh_de_tap_hop_bpt', 'Mệnh đề, Tập hợp & Hệ bất phương trình bậc nhất hai ẩn', 1, 8),
            ('ham_so_bac_hai', 'Hàm số bậc hai, Đồ thị Parabol & Dấu tam thức bậc hai', 9, 13),
            ('he_thuc_luong_vecto', 'Hệ thức lượng trong tam giác, Vectơ & Tích vô hướng', 13, 19),
            ('to_hop_nhi_thuc', 'Đại số tổ hợp, Nhị thức Newton & Xác suất cổ điển', 20, 27),
            ('toa_do_mat_phang_oxy', 'Phương pháp tọa độ trong mặt phẳng Oxy & Ba đường Conic', 28, 35),
        ],
        'VAT_LY': [
            ('dong_hoc_chuyen_dong', 'Động học: Vận tốc, Gia tốc, Rơi tự do & Chuyển động ném', 1, 12),
            ('dong_luc_hoc_nang_luong', 'Ba định luật Newton, Cân bằng lực, Công – Năng lượng & Động lượng', 13, 35),
        ],
        'HOA_HOC': [
            ('cau_tao_nguyen_tu_nhiet_hoa', 'Cấu tạo nguyên tử, Bảng tuần hoàn & Liên kết hóa học', 1, 16),
            ('phan_ung_oxi_hoa_khu_toc_do', 'Phản ứng oxi hóa – khử, Enthalpy, Tốc độ phản ứng & Nhóm Halogen', 17, 35),
        ],
        'SINH_HOC': [
            ('sinh_hoc_te_bao', 'Thành phần hóa học tế bào, Cấu trúc tế bào & Truyền tin tế bào', 1, 18),
            ('chu_ky_te_bao_vi_sinh', 'Chu kỳ tế bào (Nguyên phân, Giảm phân), Công nghệ tế bào & Vi sinh vật', 19, 35),
        ],
        'TIN_HOC': [
            ('bieu_dien_du_lieu_mang', 'Thông tin – Dữ liệu số, Thiết bị thông minh & An toàn không gian mạng', 1, 15),
            ('lap_trinh_python_co_ban', 'Ngôn ngữ lập trình Python: Rẽ nhánh, Vòng lặp, Danh sách & Hàm', 16, 35),
        ],
        'CONG_NGHE_CN': [
            ('thiet_ke_ky_thuat_ban_ve', 'Hệ thống kỹ thuật, Bản vẽ kỹ thuật hình chiếu & Thiết kế kỹ thuật', 1, 35),
        ],
        'CONG_NGHE_NN': [
            ('dat_trong_va_phan_bon', 'Đất trồng, Độ chua pH & Công nghệ phân bón vi sinh', 1, 18),
            ('cong_nghe_trong_trot_ipm', 'Nhân giống cây trồng & Quản lý dịch hại tổng hợp IPM', 19, 35),
        ],
        'LICH_SU': [
            ('van_minh_the_gioi_co_trung', 'Sử học & Một số nền văn minh thế giới thời cổ – trung đại', 1, 18),
            ('van_minh_dai_viet_cong_dong_dan_toc', 'Các nền văn minh cổ trên đất nước Việt Nam, Văn minh Đại Việt & Cộng đồng 54 dân tộc', 19, 35),
        ],
        'DIA_LY': [
            ('dia_ly_tu_nhien_dai_cuong', 'Bản đồ học, Thạch quyển, Khí quyển, Thủy quyển & Sinh quyển', 1, 17),
            ('dia_ly_kinh_te_xa_hoi_dai_cuong', 'Địa lí dân cư, Nguồn lực phát triển kinh tế & Phát triển bền vững', 18, 35),
        ],
        'GDKT_PL': [
            ('co_che_thi_truong_hien_phap', 'Các hoạt động kinh tế, Cơ chế thị trường, Ngân sách – Thuế & Tín dụng', 1, 18),
            ('he_thong_chinh_tri_phap_luat', 'Hệ thống pháp luật, Hiến pháp nước CHXHCN Việt Nam & Bộ máy nhà nước', 19, 35),
        ],
        'TIENG_ANH': [
            ('grammar_vocabulary_collocation', 'Family Life, Humans and the Environment, Music & For a Better Community', 1, 17),
            ('reading_comprehension_inference', 'Inventions, Gender Equality, International Organisations & Ecotourism', 18, 35),
        ],
        'NGU_VAN': [
            ('doc_hieu_van_ban_nghi_luan', 'Thần thoại, Sử thi, Thơ Đường luật, Chèo/Tuồng & Văn bản thông tin', 1, 18),
            ('nghi_luan_xa_hoi_van_hoc', 'Thơ Nguyễn Trãi, Truyện hiện đại & Nghị luận xã hội về bản sắc cá nhân', 19, 35),
        ],
    },
}


def compute_academic_calendar(ref_date: date | None = None) -> dict[str, Any]:
    """Tính động năm học, năm thi THPT mục tiêu (`target_exam_year`) và tuần học thực tế từ mốc `05/09`.
    Công thức chuẩn:
    - Nếu `month >= 9`: năm học là `N - (N+1)`, `target_exam_year = N + 1`.
    - Nếu `month < 9`: năm học là `(N-1) - N`, `target_exam_year = N`.
    """
    d = ref_date or datetime.now(timezone.utc).date()
    if d.month >= 9:
        start_year = d.year
        target_exam_year = d.year + 1
    else:
        start_year = d.year - 1
        target_exam_year = d.year

    school_start = date(start_year, 9, 5)
    delta_days = (d - school_start).days
    if delta_days < 0:
        school_week = 1
    else:
        school_week = max(1, min(37, (delta_days // 7) + 1))

    semester = 1 if school_week <= 18 else (2 if school_week <= 35 else 3)
    return {
        'asOfDate': d.isoformat(),
        'startYear': start_year,
        'targetExamYear': target_exam_year,
        'academicYear': f'{start_year}-{target_exam_year}',
        'schoolStartAnchor': school_start.isoformat(),
        'schoolWeek': school_week,
        'semester': semester,
    }


def build_baseline_pacing_matrix(school_week: int) -> dict[str, dict[str, dict[str, Any]]]:
    """Xây dựng ma trận tiến độ `studiedTopics` / `currentTopics` / `upcomingTopics`
    cho cả 3 khối `10, 11, 12` và toàn bộ 11 môn THPT tại tuần học `school_week`."""
    grades_out: dict[str, dict[str, dict[str, Any]]] = {}
    for grade_key, subj_map in GDPT2018_35WEEK_CURRICULUM.items():
        grades_out[grade_key] = {}
        for subj_code, units in subj_map.items():
            studied: list[dict[str, Any]] = []
            current: list[dict[str, Any]] = []
            upcoming: list[dict[str, Any]] = []
            for tid, title_vi, w_start, w_end in units:
                entry = {
                    'topicId': tid,
                    'titleVi': title_vi,
                    'startWeek': w_start,
                    'endWeek': w_end,
                }
                if w_end < school_week:
                    studied.append(entry)
                elif w_start <= school_week <= w_end:
                    current.append(entry)
                else:
                    upcoming.append(entry)
            if not current and studied:
                current.append(studied[-1])
            elif not current and upcoming:
                current.append(upcoming[0])
            grades_out[grade_key][subj_code] = {
                'studiedTopics': studied,
                'currentTopics': current,
                'upcomingTopics': upcoming,
            }
    return grades_out


def call_gemini_with_search_grounding(
    settings: Settings,
    prompt: str,
    *,
    timeout_seconds: float = 22.0,
) -> tuple[dict[str, Any], list[dict[str, str]]]:
    """Gọi `gemini-3.5-flash` (hoặc model chính trong `Settings`) kèm công cụ **Google Search Grounding**
    (`tools: [{"google_search": {}}]`) để lấy dữ liệu thời gian thực từ web."""
    if settings.gemini_mock_mode or not settings.has_gemini_key:
        return {}, []

    candidate_models: list[str] = []
    for m in (
        settings.gemini_primary_model,
        'gemini-3-flash-preview',
        settings.gemini_fast_model,
    ):
        clean_m = (m or '').strip()
        if clean_m and clean_m not in candidate_models:
            candidate_models.append(clean_m)

    body: dict[str, Any] = {}
    try:
        with httpx.Client(timeout=timeout_seconds) as client:
            for model_name in candidate_models:
                url = f'{settings.gemini_api_base_url.rstrip("/")}/v1beta/models/{model_name}:generateContent'
                payload: dict[str, Any] = {
                    'contents': [{'role': 'user', 'parts': [{'text': prompt}]}],
                    'tools': [{'google_search': {}}],
                    'generationConfig': {
                        'temperature': 0.2,
                        'maxOutputTokens': 1800,
                    },
                }
                if model_name.startswith('gemini-3'):
                    payload['generationConfig']['thinkingConfig'] = {'thinkingLevel': 'low'}
                resp = client.post(
                    url,
                    headers={
                        'x-goog-api-key': settings.get_gemini_secret(),
                        'Content-Type': 'application/json',
                    },
                    json=payload,
                )
                if resp.status_code < 400:
                    body = resp.json()
                    break
                logger.warning(
                    'Gemini Search Grounding (%s) returned HTTP %s',
                    model_name,
                    resp.status_code,
                )
            if not body:
                return {}, []
    except Exception as exc:
        logger.warning('Gemini Search Grounding network error: %s', exc)
        return {}, []

    text = _extract_candidate_text(body)
    parsed = _parse_json_object(text) if text else {}

    sources: list[dict[str, str]] = []
    candidates = body.get('candidates') or []
    if candidates and isinstance(candidates[0], dict):
        gm = candidates[0].get('groundingMetadata') or {}
        for chunk in gm.get('groundingChunks') or []:
            web = chunk.get('web') if isinstance(chunk, dict) else None
            if isinstance(web, dict) and web.get('uri'):
                sources.append(
                    {
                        'title': str(web.get('title') or '')[:140],
                        'uri': str(web.get('uri') or '')[:300],
                    }
                )
    return parsed, sources[:10]


def sync_daily_curriculum_pacing(
    store: FirestoreBankStore,
    *,
    settings: Settings | None = None,
    ref_date: date | None = None,
    enable_live_grounding: bool = True,
) -> dict[str, Any]:
    """Job hàng ngày (00:00): cập nhật `curriculum_pacing/latest` cho cả 3 khối 10, 11, 12."""
    cfg = settings or get_settings()
    cal = compute_academic_calendar(ref_date)
    school_week = int(cal['schoolWeek'])
    grades_matrix = build_baseline_pacing_matrix(school_week)

    grounded_notes_vi = (
        f'Tuần học thứ {school_week} năm học {cal["academicYear"]} '
        f'(Học kỳ {cal["semester"]}, hướng tới Kỳ thi THPT {cal["targetExamYear"]}).'
    )
    grounding_sources: list[dict[str, str]] = []
    grounding_used = False

    if enable_live_grounding:
        prompt = (
            f'Hôm nay là ngày {cal["asOfDate"]} (tuần học thứ {school_week} tính từ khai giảng 05/09/{cal["startYear"]}, '
            f'năm học {cal["academicYear"]}). Hãy tra cứu phân phối chương trình GDPT 2018 thực tế tại các trường THPT Việt Nam '
            f'cho cả 3 khối 10, 11, 12 ở thời điểm tuần {school_week} và trả về duy nhất 1 JSON object có dạng:\n'
            '{"pacingSummaryVi": "tóm tắt 2 câu tiến độ thực tế trên lớp hiện tại", '
            '"grade12Highlights": {"TOAN": "...", "VAT_LY": "...", "HOA_HOC": "...", "TIENG_ANH": "..."}}'
        )
        grounded_json, grounding_sources = call_gemini_with_search_grounding(cfg, prompt)
        if grounded_json.get('pacingSummaryVi'):
            grounded_notes_vi = str(grounded_json['pacingSummaryVi']).strip()[:420]
            grounding_used = True
        hl12 = grounded_json.get('grade12Highlights')
        if isinstance(hl12, dict):
            for scode, note in hl12.items():
                clean_s = str(scode).strip().upper()
                if clean_s in grades_matrix['12'] and note:
                    grades_matrix['12'][clean_s]['realtimeSchoolNoteVi'] = str(note).strip()[:200]

    doc_payload: dict[str, Any] = {
        'docId': 'latest',
        'academicYear': cal['academicYear'],
        'targetExamYear': cal['targetExamYear'],
        'asOfDate': cal['asOfDate'],
        'schoolStartAnchor': cal['schoolStartAnchor'],
        'schoolWeek': school_week,
        'semester': cal['semester'],
        'pacingSummaryVi': grounded_notes_vi,
        'groundingModel': cfg.gemini_primary_model,
        'groundingUsed': grounding_used,
        'groundingSources': grounding_sources,
        'difficultyPolicy': {
            'CURRENT_STUDYING': '7.0-8.5 (Thông hiểu – Vận dụng)',
            'REVIEW_STUDIED': '8.5-9.5+ (Vận dụng – Vận dụng cao, lồng ghép bối cảnh thực tế năm hiện tại)',
        },
        'grades': grades_matrix,
        'syncedAt': datetime.now(timezone.utc).isoformat(),
    }

    store.set_document('curriculum_pacing', 'latest', doc_payload, merge=False)
    snapshot_id = f'{cal["academicYear"]}_W{school_week:02d}'
    store.set_document('curriculum_pacing', snapshot_id, doc_payload, merge=False)
    return doc_payload


QD764_SUBJECT_GROUP_BLUEPRINTS: dict[str, dict[str, Any]] = {
    'MATH_3PART': {
        'subjects': ['TOAN'],
        'parts': ['MULTIPLE_CHOICE', 'TRUE_FALSE', 'SHORT_ANSWER'],
        'shortAnswerMaxChars': 4,
        'shortAnswerAllowedChars': '0-9, dấu âm (-), dấu phẩy thập phân (,)',
        'officialCounts': {'MULTIPLE_CHOICE': 12, 'TRUE_FALSE': 4, 'SHORT_ANSWER': 6},
    },
    'SCIENCE_TECH_3PART': {
        'subjects': ['VAT_LY', 'HOA_HOC', 'SINH_HOC', 'TIN_HOC', 'CONG_NGHE_CN', 'CONG_NGHE_NN'],
        'parts': ['MULTIPLE_CHOICE', 'TRUE_FALSE', 'SHORT_ANSWER'],
        'shortAnswerMaxChars': 4,
        'shortAnswerAllowedChars': '0-9, dấu âm (-), dấu phẩy thập phân (,)',
        'officialCounts': {'MULTIPLE_CHOICE': 18, 'TRUE_FALSE': 4, 'SHORT_ANSWER': 6},
    },
    'SOCIAL_2PART': {
        'subjects': ['LICH_SU', 'DIA_LY', 'GDKT_PL'],
        'parts': ['MULTIPLE_CHOICE', 'TRUE_FALSE'],
        'requiresLeadInSourcePassage': True,
        'officialCounts': {'MULTIPLE_CHOICE': 24, 'TRUE_FALSE': 4},
    },
    'ENGLISH_NEW_MCQ': {
        'subjects': ['TIENG_ANH'],
        'parts': ['MULTIPLE_CHOICE'],
        'archetypes': [
            'ANNOUNCEMENT_LEAFLET_CLOZE',
            'DIALOGUE_LETTER_PARAGRAPH_ARRANGEMENT',
            'EXTENDED_READING_COMPREHENSION',
        ],
        'officialCounts': {'MULTIPLE_CHOICE': 40},
    },
}


def sync_yearly_exam_blueprint(
    store: FirestoreBankStore,
    *,
    settings: Settings | None = None,
    ref_date: date | None = None,
    enable_live_grounding: bool = True,
) -> dict[str, Any]:
    """Job cập nhật xu hướng đề thi & bối cảnh thực tế theo năm vào `exam_blueprints/{target_exam_year}`."""
    cfg = settings or get_settings()
    cal = compute_academic_calendar(ref_date)
    exam_year = int(cal['targetExamYear'])
    current_year = int(cal['asOfDate'][:4])

    default_contexts: list[str] = [
        f'Hệ thống UAV logistics & trạm theo dõi không lưu tầm thấp tại Việt Nam ({current_year}–{exam_year})',
        f'Mục tiêu chuyển dịch năng lượng xanh Net-Zero, điện gió ngoài khơi & pin lưu trữ ({exam_year})',
        f'Hạ tầng trung tâm dữ liệu AI, công nghiệp bán dẫn & chuyển đổi số quốc gia ({current_year}–{exam_year})',
        f'Số liệu xuất nhập khẩu nông – thủy sản, tăng trưởng GDP các vùng kinh tế và đô thị hóa mới ({current_year})',
        f'Ứng dụng công nghệ sinh học phân tử, y sinh chính xác & nông nghiệp tuần hoàn phát thải thấp ({exam_year})',
    ]
    trend_notes_vi = (
        f'Kỳ thi Tốt nghiệp THPT {exam_year} bám sát QĐ 764/QĐ-BGDĐT: tăng tỷ trọng câu hỏi gắn bối cảnh thực tiễn, '
        'bảng số liệu/tư liệu gốc, đánh giá năng lực giải quyết vấn đề nhiều bước thay vì mẹo bấm máy cơ học.'
    )
    grounding_sources: list[dict[str, str]] = []
    grounding_used = False

    if enable_live_grounding:
        prompt = (
            f'Hãy tìm kiếm thông tin mới nhất của Bộ GD&ĐT về cấu trúc đề minh họa và xu hướng ra đề thi Tốt nghiệp THPT năm {exam_year} '
            f'(theo QĐ 764/QĐ-BGDĐT, chương trình GDPT 2018), cùng 5 bối cảnh kinh tế - khoa học - xã hội thực tế nổi bật của Việt Nam '
            f'giai đoạn {current_year}-{exam_year} phù hợp đưa vào bài toán ứng dụng THPT. '
            'Trả về duy nhất 1 JSON object: {"moetTrendNotesVi": "...", "realWorldContexts": ["...", "...", "...", "...", "..."]}'
        )
        grounded_json, grounding_sources = call_gemini_with_search_grounding(cfg, prompt)
        if grounded_json.get('moetTrendNotesVi'):
            trend_notes_vi = str(grounded_json['moetTrendNotesVi']).strip()[:500]
            grounding_used = True
        ctx_list = grounded_json.get('realWorldContexts')
        if isinstance(ctx_list, list) and len(ctx_list) >= 2:
            default_contexts = [str(x).strip()[:220] for x in ctx_list if str(x).strip()][:8]
            grounding_used = True

    blueprint_doc: dict[str, Any] = {
        'examYear': exam_year,
        'targetExamYear': exam_year,
        'academicYear': cal['academicYear'],
        'regulationCode': 'QĐ 764/QĐ-BGDĐT',
        'moetTrendNotesVi': trend_notes_vi,
        'realWorldContexts': default_contexts,
        'subjectGroupBlueprints': QD764_SUBJECT_GROUP_BLUEPRINTS,
        'groundingModel': cfg.gemini_primary_model,
        'groundingUsed': grounding_used,
        'groundingSources': grounding_sources,
        'syncedAt': datetime.now(timezone.utc).isoformat(),
    }

    store.set_document('exam_blueprints', str(exam_year), blueprint_doc, merge=False)
    return blueprint_doc


def main() -> int:
    parser = argparse.ArgumentParser(
        description='Sync daily GDPT 2018 curriculum pacing (Grades 10-12) and yearly MoET exam blueprint.'
    )
    parser.add_argument(
        '--mode',
        choices=('all', 'daily', 'blueprint'),
        default='all',
        help='Run daily curriculum job, yearly blueprint job, or both.',
    )
    parser.add_argument(
        '--date',
        type=str,
        default='',
        help='Optional ISO reference date YYYY-MM-DD (defaults to today).',
    )
    parser.add_argument(
        '--offline-only',
        action='store_true',
        help='Skip live Gemini Google Search Grounding HTTP call (use deterministic GDPT 2018 baseline).',
    )
    args = parser.parse_args()

    ref_d = date.fromisoformat(args.date.strip()) if args.date.strip() else None
    store, session = FirestoreBankStore.from_default_engine()
    try:
        out: dict[str, Any] = {}
        if args.mode in {'all', 'daily'}:
            pacing = sync_daily_curriculum_pacing(
                store,
                ref_date=ref_d,
                enable_live_grounding=not args.offline_only,
            )
            out['curriculumPacing'] = {
                'docPath': 'curriculum_pacing/latest',
                'academicYear': pacing['academicYear'],
                'targetExamYear': pacing['targetExamYear'],
                'schoolWeek': pacing['schoolWeek'],
                'groundingUsed': pacing['groundingUsed'],
                'pacingSummaryVi': pacing['pacingSummaryVi'],
                'gradesSynced': sorted(pacing['grades'].keys()),
            }
        if args.mode in {'all', 'blueprint'}:
            bp = sync_yearly_exam_blueprint(
                store,
                ref_date=ref_d,
                enable_live_grounding=not args.offline_only,
            )
            out['examBlueprint'] = {
                'docPath': f'exam_blueprints/{bp["targetExamYear"]}',
                'targetExamYear': bp['targetExamYear'],
                'groundingUsed': bp['groundingUsed'],
                'realWorldContextsCount': len(bp['realWorldContexts']),
                'moetTrendNotesVi': bp['moetTrendNotesVi'],
            }
        print(json.dumps(out, ensure_ascii=False, indent=2))
        return 0
    finally:
        session.close()


if __name__ == '__main__':
    raise SystemExit(main())
