"""Standalone Game Cafe Engine cho `services/ios_web_api` (T223).

Gồm:
1. Danh mục Khối 10/11/12 -> 12 môn THPT (tách CONG_NGHE_CN / CONG_NGHE_NN) -> Chương/Chủ đề.
2. Boss AI Hierarchical FSM + Utility Scoring + Hysteresis (`PROBE -> PRESSURE -> COUNTER_WEAKNESS -> FINAL_OVERDRIVE -> STAGGERED -> DEFEATED`) + 4 vật phẩm Cafe.
3. Cốt truyện 4 chương 4:59 sáng & Nhiệm vụ Ngày/Tuần (idempotent claim).
4. Bảng xếp hạng 5 tab (`weekly | monthly | streak | boss | subject`) tính từ dữ liệu DB thật + Danh hiệu Tuần/Tháng.

TUYỆT ĐỐI không lộ từ kỹ thuật cấm trên chuỗi hiển thị học sinh.
"""

from __future__ import annotations

from datetime import datetime, timedelta, timezone
import json
from typing import Any
import uuid

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.db import (
    AlarmSession,
    Attempt,
    FocusShiftSession,
    User,
    UserWallet,
    WalletLedger,
    XpLedger,
    utc_now,
)
from app.models import AdaptiveTopicState, UserEquippedTitle, UserGameProgress
from app.repositories.challenge_repository import CURATED_MULTI_FORMAT_QUESTIONS

# --- 1. Curriculum Catalog: Grade 10/11/12 -> 12 Subjects -> Specific Chapters ---
SUBJECT_LABELS_VI: dict[str, str] = {
    'TOAN': 'Toán',
    'VAT_LY': 'Vật lí',
    'HOA_HOC': 'Hóa học',
    'SINH_HOC': 'Sinh học',
    'NGU_VAN': 'Ngữ văn',
    'TIENG_ANH': 'Tiếng Anh',
    'LICH_SU': 'Lịch sử',
    'DIA_LY': 'Địa lí',
    'GDKT_PL': 'GDKT & PL',
    'TIN_HOC': 'Tin học',
    'CONG_NGHE_CN': 'Công nghệ Công nghiệp',
    'CONG_NGHE_NN': 'Công nghệ Nông nghiệp',
}

CURRICULUM_CHAPTERS: dict[str, dict[str, list[tuple[str, str]]]] = {
    '12': {
        'TOAN': [
            ('khao_sat_ham_so', 'Ứng dụng đạo hàm & khảo sát hàm số'),
            ('vecto_khong_gian_oxyz', 'Vectơ & hệ tọa độ Oxyz'),
            ('nguyen_ham_tich_phan', 'Nguyên hàm, tích phân & ứng dụng'),
            ('mau_so_lieu_ghep_nhom', 'Thống kê mẫu số liệu ghép nhóm'),
            ('xac_suat_co_dieu_kien', 'Xác suất có điều kiện'),
        ],
        'VAT_LY': [
            ('vat_ly_nhiet', 'Vật lí nhiệt & chuyển thể'),
            ('khi_ly_tuong', 'Khí lí tưởng (Boyle – Charles)'),
            ('tu_truong_cam_ung', 'Từ trường & cảm ứng điện từ'),
            ('vat_ly_hat_nhan', 'Vật lí hạt nhân & phóng xạ'),
        ],
        'HOA_HOC': [
            ('este_lipid', 'Ester – Lipid & xà phòng'),
            ('carbohydrate', 'Carbohydrate'),
            ('amine_amino_protein', 'Amine, Amino acid & Protein'),
            ('polymer', 'Polymer & vật liệu'),
            ('dien_hoa_kim_loai', 'Pin điện hóa & điện phân'),
        ],
        'SINH_HOC': [
            ('di_truyen_phan_tu', 'Di truyền phân tử & điều hòa gene'),
            ('quy_luat_di_truyen', 'Quy luật di truyền Mendel – liên kết'),
            ('tien_hoa_sinh_thai', 'Tiến hóa & sinh thái học'),
        ],
        'NGU_VAN': [
            ('doc_hieu_tho_truyen', 'Đọc hiểu thơ & truyện hiện đại'),
            ('nghi_luan_xa_hoi', 'Nghị luận xã hội'),
            ('nghi_luan_van_hoc', 'Nghị luận văn học'),
        ],
        'TIENG_ANH': [
            ('grammar_habit_focus', 'Ngữ pháp & từ vựng trọng tâm'),
            ('reading_cloze', 'Đọc điền & sắp xếp đoạn văn'),
            ('reading_comprehension', 'Đọc hiểu chuyên sâu'),
        ],
        'LICH_SU': [
            ('the_gioi_1945_nay', 'Thế giới từ năm 1945 đến nay'),
            ('cach_mang_thang_tam', 'Cách mạng tháng Tám & kháng chiến'),
            ('doi_moi_viet_nam', 'Công cuộc Đổi mới ở Việt Nam'),
        ],
        'DIA_LY': [
            ('dia_ly_tu_nhien_vn', 'Địa lí tự nhiên Việt Nam'),
            ('dia_ly_dan_cu_kinh_te', 'Dân cư & các ngành kinh tế'),
            ('vung_kinh_te_vn', 'Các vùng kinh tế trọng điểm'),
        ],
        'GDKT_PL': [
            ('tang_truong_hoi_nhap', 'Tăng trưởng & hội nhập kinh tế'),
            ('quyen_nghia_vu_cong_dan', 'Quyền & nghĩa vụ công dân'),
            ('phap_luat_quoc_te', 'Một số vấn đề pháp luật quốc tế'),
        ],
        'TIN_HOC': [
            ('tri_tue_nhan_tao_mang', 'Mạng máy tính & ứng dụng thông minh'),
            ('html_css_web', 'Thiết kế trang web cơ bản'),
            ('khoa_hoc_du_lieu_csdl', 'Tổ chức & khai thác dữ liệu'),
        ],
        'CONG_NGHE_CN': [
            ('ky_thuat_dien_ba_pha', 'Mạch điện xoay chiều ba pha'),
            ('dien_gia_dinh_an_toan', 'An toàn & thiết bị điện gia đình'),
            ('linh_kien_dien_tu_co_ban', 'Linh kiện & mạch điện tử cơ bản'),
            ('ban_ve_ky_thuat', 'Bản vẽ kỹ thuật & cơ khí'),
        ],
        'CONG_NGHE_NN': [
            ('lam_nghiep_ben_vung', 'Lâm nghiệp bền vững'),
            ('moi_truong_nuoi_thuy_san', 'Môi trường nước & thủy sản'),
            ('cong_nghe_chan_nuoi', 'Chăm sóc & phòng bệnh vật nuôi'),
        ],
    },
    '11': {
        'TOAN': [
            ('ham_so_luong_giac', 'Hàm số & phương trình lượng giác'),
            ('day_so_cap_so', 'Dãy số, cấp số cộng & nhân'),
            ('gioi_han_lien_tuc', 'Giới hạn & hàm số liên tục'),
            ('dao_ham_11', 'Đạo hàm & tiếp tuyến'),
            ('quan_he_vuong_goc', 'Quan hệ vuông góc trong không gian'),
        ],
        'VAT_LY': [
            ('dao_dong_co', 'Dao động điều hòa'),
            ('song_co_anh_sang', 'Sóng cơ & giao thoa sóng'),
            ('dien_truong', 'Điện trường & tụ điện'),
            ('dong_dien_khong_doi', 'Dòng điện không đổi'),
        ],
        'HOA_HOC': [
            ('can_bang_hoa_hoc', 'Cân bằng hóa học & pH dung dịch'),
            ('nitrogen_sulfur', 'Nitrogen & Sulfur'),
            ('hydrocarbon', 'Hydrocarbon & dẫn xuất'),
        ],
    },
    '10': {
        'TOAN': [
            ('menh_de_tap_hop', 'Mệnh đề & tập hợp'),
            ('ham_so_bac_hai', 'Hàm số bậc hai & đồ thị'),
            ('vecto_mat_phang', 'Vectơ trong mặt phẳng'),
            ('to_hop_xac_suat_10', 'Đại số tổ hợp & xác suất'),
        ],
        'VAT_LY': [
            ('dong_hoc_10', 'Động học & chuyển động thẳng'),
            ('dong_luc_hoc_newton', 'Các định luật Newton'),
            ('nang_luong_bao_toan', 'Công, năng lượng & bảo toàn'),
        ],
        'HOA_HOC': [
            ('cau_tao_nguyen_tu', 'Cấu tạo nguyên tử & bảng tuần hoàn'),
            ('lien_ket_hoa_hoc', 'Liên kết hóa học'),
            ('phan_ung_oxi_hoa_khu', 'Phản ứng oxi hóa – khử'),
        ],
    },
}

SUBJECT_BOSS_ROSTER: dict[str, dict[str, str]] = {
    'TOAN': {'bossId': 'boss_toan_oxyz', 'nameVi': 'Thống Lĩnh Không Gian Oxyz'},
    'VAT_LY': {'bossId': 'boss_vat_ly_cam_ung', 'nameVi': 'Lõi Cảm Ứng Từ Cao Áp'},
    'HOA_HOC': {'bossId': 'boss_hoa_hoc_gia_kim', 'nameVi': 'Giả Kim Đại Sư Phản Ứng'},
    'SINH_HOC': {'bossId': 'boss_sinh_hoc_gen', 'nameVi': 'Người Gác Chuỗi Xoắn Gen'},
    'NGU_VAN': {'bossId': 'boss_ngu_van_luandiem', 'nameVi': 'Bậc Thầy Lập Luận Sóng Chữ'},
    'TIENG_ANH': {'bossId': 'boss_tieng_anh_ngu_canh', 'nameVi': 'Kỵ Sĩ Mạch Văn Thời Gian'},
    'LICH_SU': {'bossId': 'boss_lich_su_moc_son', 'nameVi': 'Hộ Vệ Biên Niên Mốc Son'},
    'DIA_LY': {'bossId': 'boss_dia_ly_luu_vuc', 'nameVi': 'Người Giữ Bản Đồ Khí Hậu'},
    'GDKT_PL': {'bossId': 'boss_gdkt_phap_ly', 'nameVi': 'Cán Cân Kinh Tế Pháp Quy'},
    'TIN_HOC': {'bossId': 'boss_tin_hoc_du_lieu', 'nameVi': 'Thủ Lĩnh Bảng Dữ Liệu'},
    'CONG_NGHE_CN': {'bossId': 'boss_cn_ba_pha', 'nameVi': 'Người Giữ Mạch Điện Ba Pha'},
    'CONG_NGHE_NN': {'bossId': 'boss_nn_sinh_thai', 'nameVi': 'Hộ Vệ Vườn Sinh Thái Xanh'},
}

PHASE_LABELS_VI: dict[str, str] = {
    'PROBE': 'Thăm dò',
    'PRESSURE': 'Gây áp lực',
    'COUNTER_WEAKNESS': 'Đánh điểm yếu',
    'FINAL_OVERDRIVE': 'Cuồng nộ',
    'STAGGERED': 'Choáng',
    'DEFEATED': 'Đã hạ',
}

_HP_HYSTERESIS: dict[str, tuple[float, float]] = {
    'PROBE': (0.75, 1.01),
    'PRESSURE': (0.45, 0.79),
    'COUNTER_WEAKNESS': (0.20, 0.49),
    'FINAL_OVERDRIVE': (0.001, 0.24),
}

CAFE_ITEMS_DEF: tuple[dict[str, Any], ...] = (
    {'itemId': 'tra_dao_tinh_tao', 'nameVi': 'Trà đào tỉnh táo', 'effectVi': 'Hồi +20 HP học sinh.', 'count': 2},
    {'itemId': 'khien_binh_minh', 'nameVi': 'Khiên bình minh', 'effectVi': 'Chắn 1 lần sai.', 'count': 1},
    {'itemId': 'goi_y_linh', 'nameVi': 'Gợi ý của Linh', 'effectVi': 'Mở gợi ý từng bước.', 'count': 2},
    {'itemId': 'pha_giap_minh', 'nameVi': 'Phá giáp K.04', 'effectVi': 'Tăng x1,5 sát thương.', 'count': 1},
)

TITLE_DEFINITIONS: tuple[dict[str, Any], ...] = (
    # Danh hiệu Tuần
    {'titleId': 'sao_binh_minh', 'nameVi': 'Ngôi Sao Bình Minh', 'period': 'weekly', 'conditionVi': 'Học đúng nhịp 3 ngày trong tuần'},
    {'titleId': 'chien_than_de', 'nameVi': 'Chiến Thần Giải Đề', 'period': 'weekly', 'conditionVi': 'Hoàn thành từ 5 câu đúng trong tuần'},
    {'titleId': 'sat_thu_lo_hong', 'nameVi': 'Sát Thủ Lỗ Hổng', 'period': 'weekly', 'conditionVi': 'Hạ ít nhất 1 Boss môn học'},
    # Danh hiệu Tháng
    {'titleId': 'hoc_ba_binh_minh', 'nameVi': 'Học Bá Bình Minh', 'period': 'monthly', 'conditionVi': 'Đạt từ 300 điểm học trong 30 ngày'},
    {'titleId': 'ngon_lua_bat_diet', 'nameVi': 'Ngọn Lửa Bất Diệt', 'period': 'monthly', 'conditionVi': 'Giữ chuỗi 7 ngày liên tiếp'},
    {'titleId': 'chinh_phuc_459', 'nameVi': 'Chinh Phục 4:59', 'period': 'monthly', 'conditionVi': 'Hạ từ 3 Boss môn học'},
)

# Bộ câu hỏi bổ sung để mọi môn 12 môn đều có câu hỏi Boss đa dạng không trùng
_EXTRA_BOSS_QUESTIONS: dict[str, list[dict[str, Any]]] = {
    'CONG_NGHE_CN': [
        {
            'questionId': 'boss_cn_01',
            'subjectCode': 'CONG_NGHE_CN',
            'topicId': 'ky_thuat_dien_ba_pha',
            'topicTitleVi': 'Mạch điện xoay chiều ba pha',
            'questionFormat': 'multiple_choice',
            'stem': 'Trong mạch điện xoay chiều ba pha nối hình sao đối xứng, quan hệ giữa điện áp dây (Ud) và điện áp pha (Up) là gì?',
            'options': ['Ud = √3 · Up', 'Ud = Up', 'Ud = Up / √3', 'Ud = 3 · Up'],
            'correctIndex': 0,
            'hintVi': 'Mạch nối hình sao có dây trung tính chung nên Ud lớn hơn Up theo hệ số căn 3.',
            'explanationVi': 'Ở cách nối hình sao đối xứng: Id = Ip và Ud = √3 · Up (ví dụ mạng 380/220 V).',
        },
        {
            'questionId': 'boss_cn_02',
            'subjectCode': 'CONG_NGHE_CN',
            'topicId': 'dien_gia_dinh_an_toan',
            'topicTitleVi': 'An toàn & thiết bị điện gia đình',
            'questionFormat': 'multiple_choice',
            'stem': 'Thiết bị nào tự động ngắt nguồn điện khi xảy ra sự cố quá tải hoặc ngắn mạch trong nhà?',
            'options': ['Aptomat (cầu dao tự động)', 'Công tắc hai cực', 'Ổ cắm âm tường', 'Đèn báo pha'],
            'correctIndex': 0,
            'hintVi': 'Cần chọn thiết bị đóng cắt có chức năng bảo vệ quá dòng.',
            'explanationVi': 'Aptomat tự động ngắt mạch khi dòng điện vượt mức cho phép để bảo vệ đường dây và người dùng.',
        },
        {
            'questionId': 'boss_cn_03',
            'subjectCode': 'CONG_NGHE_CN',
            'topicId': 'linh_kien_dien_tu_co_ban',
            'topicTitleVi': 'Linh kiện & mạch điện tử cơ bản',
            'questionFormat': 'short_answer',
            'stem': 'Một điện trở có điện áp 12 V và dòng điện 0,5 A đi qua. Điện trở có giá trị bao nhiêu Ohm?',
            'shortAnswerCanonical': '24',
            'acceptedAnswers': ['24', '24,0'],
            'hintVi': 'Áp dụng định luật Ohm: R = U / I.',
            'explanationVi': 'Ta có R = U / I = 12 / 0,5 = 24 Ohm.',
        },
    ],
    'CONG_NGHE_NN': [
        {
            'questionId': 'boss_nn_01',
            'subjectCode': 'CONG_NGHE_NN',
            'topicId': 'moi_truong_nuoi_thuy_san',
            'topicTitleVi': 'Môi trường nước & thủy sản',
            'questionFormat': 'multiple_choice',
            'stem': 'Biện pháp nào giúp tăng nhanh hàm lượng oxy hòa tan trong ao nuôi thủy sản khi trời nóng bức?',
            'options': ['Bật quạt nước và sục khí', 'Tắt toàn bộ máy bơm', 'Tăng lượng thức ăn viên', 'Bón thêm phân đạm'],
            'correctIndex': 0,
            'hintVi': 'Oxy khuếch tán mạnh hơn khi tăng diện tích mặt thoáng tiếp xúc không khí.',
            'explanationVi': 'Quạt nước và sục khí giúp đảo trộn nước, đưa oxy từ khí quyển hòa tan vào ao nuôi.',
        },
        {
            'questionId': 'boss_nn_02',
            'subjectCode': 'CONG_NGHE_NN',
            'topicId': 'lam_nghiep_ben_vung',
            'topicTitleVi': 'Lâm nghiệp bền vững',
            'questionFormat': 'multiple_choice',
            'stem': 'Mục tiêu chính của việc trồng rừng phòng hộ đầu nguồn là gì?',
            'options': ['Giữ đất, điều tiết nguồn nước', 'Khai thác gỗ lấy củi nhanh', 'Làm đất canh tác ngắn ngày', 'Xây dựng khu công nghiệp'],
            'correctIndex': 0,
            'hintVi': 'Rễ cây rừng giúp hạn chế xói mòn và lũ quét.',
            'explanationVi': 'Rừng phòng hộ đầu nguồn bảo vệ đất, chống xói mòn và điều hòa dòng chảy cho hạ lưu.',
        },
    ],
    'TOAN': [
        {
            'questionId': 'boss_toan_01',
            'subjectCode': 'TOAN',
            'topicId': 'khao_sat_ham_so',
            'topicTitleVi': 'Ứng dụng đạo hàm & khảo sát hàm số',
            'questionFormat': 'multiple_choice',
            'stem': 'Cho hàm số y = x³ - 3x + 2. Giá trị cực đại của hàm số bằng bao nhiêu?',
            'options': ['4', '0', '2', '-2'],
            'correctIndex': 0,
            'hintVi': 'Tính y\' = 3x² - 3 = 0 và xét dấu quanh x = -1.',
            'explanationVi': 'Tại x = -1, y\' đổi dấu từ dương sang âm nên giá trị cực đại là y(-1) = 4.',
        },
        {
            'questionId': 'boss_toan_02',
            'subjectCode': 'TOAN',
            'topicId': 'nguyen_ham_tich_phan',
            'topicTitleVi': 'Nguyên hàm, tích phân & ứng dụng',
            'questionFormat': 'short_answer',
            'stem': 'Tính tích phân từ 0 đến 2 của hàm số f(x) = 3x².',
            'shortAnswerCanonical': '8',
            'acceptedAnswers': ['8', '8,0'],
            'hintVi': 'Nguyên hàm của 3x² là x³.',
            'explanationVi': '∫₀² 3x² dx = [x³]₀² = 2³ - 0³ = 8.',
        },
        {
            'questionId': 'boss_toan_03',
            'subjectCode': 'TOAN',
            'topicId': 'vecto_khong_gian_oxyz',
            'topicTitleVi': 'Vectơ & hệ tọa độ Oxyz',
            'questionFormat': 'multiple_choice',
            'stem': 'Trong không gian Oxyz, vectơ pháp tuyến của mặt phẳng (P): 2x - y + 3z - 5 = 0 là:',
            'options': ['(2; -1; 3)', '(2; 1; 3)', '(-2; -1; 3)', '(2; -1; -5)'],
            'correctIndex': 0,
            'hintVi': 'Đọc trực tiếp hệ số trước x, y, z.',
            'explanationVi': 'Mặt phẳng Ax + By + Cz + D = 0 có một vectơ pháp tuyến n = (A; B; C) = (2; -1; 3).',
        },
        {
            'questionId': 'boss_toan_04',
            'subjectCode': 'TOAN',
            'topicId': 'mau_so_lieu_ghep_nhom',
            'topicTitleVi': 'Thống kê mẫu số liệu ghép nhóm',
            'questionFormat': 'short_answer',
            'stem': 'Mẫu số liệu có tứ phân vị thứ nhất Q₁ = 12 và thứ ba Q₃ = 20. Khoảng tứ phân vị ΔQ bằng bao nhiêu?',
            'shortAnswerCanonical': '8',
            'acceptedAnswers': ['8', '8,0'],
            'hintVi': 'Khoảng tứ phân vị ΔQ = Q₃ - Q₁.',
            'explanationVi': 'ΔQ = Q₃ - Q₁ = 20 - 12 = 8.',
        },
    ],
    'VAT_LY': [
        {
            'questionId': 'boss_ly_01',
            'subjectCode': 'VAT_LY',
            'topicId': 'vat_ly_nhiet',
            'topicTitleVi': 'Vật lí nhiệt & chuyển thể',
            'questionFormat': 'short_answer',
            'stem': 'Nhiệt độ 27°C tương ứng với bao nhiêu Kelvin (làm tròn theo công thức T = t + 273)?',
            'shortAnswerCanonical': '300',
            'acceptedAnswers': ['300'],
            'hintVi': 'Cộng thêm 273 vào nhiệt độ tính theo °C.',
            'explanationVi': 'T = 27 + 273 = 300 K.',
        },
        {
            'questionId': 'boss_ly_02',
            'subjectCode': 'VAT_LY',
            'topicId': 'khi_ly_tuong',
            'topicTitleVi': 'Khí lí tưởng (Boyle – Charles)',
            'questionFormat': 'multiple_choice',
            'stem': 'Trong quá trình đẳng nhiệt của một lượng khí lí tưởng xác định, khi thể tích giảm đi một nửa thì áp suất thay đổi thế nào?',
            'options': ['Tăng gấp đôi', 'Giảm một nửa', 'Không đổi', 'Tăng gấp bốn'],
            'correctIndex': 0,
            'hintVi': 'Định luật Boyle: p · V = hằng số.',
            'explanationVi': 'Vì p tỉ lệ nghịch với V nên V giảm 2 lần thì p tăng 2 lần.',
        },
        {
            'questionId': 'boss_ly_03',
            'subjectCode': 'VAT_LY',
            'topicId': 'tu_truong_cam_ung',
            'topicTitleVi': 'Từ trường & cảm ứng điện từ',
            'questionFormat': 'multiple_choice',
            'stem': 'Suất điện động cảm ứng trong mạch kín có độ lớn tỉ lệ với đại lượng nào?',
            'options': ['Tốc độ biến thiên từ thông', 'Giá trị điện trở mạch', 'Nhiệt độ dây dẫn', 'Chiều dài dây nối nguồn'],
            'correctIndex': 0,
            'hintVi': 'Nhớ định luật Faraday về cảm ứng điện từ.',
            'explanationVi': 'Theo định luật Faraday: |e| = |ΔΦ / Δt|.',
        },
    ],
    'HOA_HOC': [
        {
            'questionId': 'boss_hoa_01',
            'subjectCode': 'HOA_HOC',
            'topicId': 'este_lipid',
            'topicTitleVi': 'Ester – Lipid & xà phòng',
            'questionFormat': 'multiple_choice',
            'stem': 'Phản ứng thủy phân chất béo trong dung dịch kiềm nóng được gọi là phản ứng gì?',
            'options': ['Xà phòng hóa', 'Trùng hợp', 'Este hóa', 'Đề hiđrat hóa'],
            'correctIndex': 0,
            'hintVi': 'Sản phẩm thu được là glycerol và muối của acid béo.',
            'explanationVi': 'Thủy phân ester hoặc chất béo trong kiềm tạo muối acid béo (xà phòng) gọi là phản ứng xà phòng hóa.',
        },
        {
            'questionId': 'boss_hoa_02',
            'subjectCode': 'HOA_HOC',
            'topicId': 'carbohydrate',
            'topicTitleVi': 'Carbohydrate',
            'questionFormat': 'multiple_choice',
            'stem': 'Chất nào sau đây là disaccharide có nhiều trong mía?',
            'options': ['Saccharose', 'Glucose', 'Starch', 'Cellulose'],
            'correctIndex': 0,
            'hintVi': 'Glucose là monosaccharide; tinh bột và cellulose là polysaccharide.',
            'explanationVi': 'Saccharose (C₁₂H₂₂O₁₁) là disaccharide cấu tạo từ 1 gốc glucose và 1 gốc fructose.',
        },
    ],
}


def _norm_grade(raw: str | int | None) -> str:
    s = str(raw or '12')
    for g in ('10', '11', '12'):
        if g in s:
            return g
    return '12'


def get_curriculum_topics(
    db: Session,
    *,
    user_id: str,
    grade: str | int = '12',
    subject_code: str = 'TOAN',
) -> dict[str, Any]:
    g = _norm_grade(grade)
    subj = str(subject_code or 'TOAN').strip().upper()
    if subj not in SUBJECT_LABELS_VI:
        subj = 'TOAN'

    chapters = (
        CURRICULUM_CHAPTERS.get(g, {}).get(subj)
        or CURRICULUM_CHAPTERS['12'].get(subj)
        or CURRICULUM_CHAPTERS['12']['TOAN']
    )

    state_rows = list(
        db.scalars(
            select(AdaptiveTopicState).where(
                AdaptiveTopicState.user_id == user_id,
                AdaptiveTopicState.subject_code == subj,
            )
        ).all()
    )
    by_code = {r.topic_code: r for r in state_rows}

    topics_out: list[dict[str, Any]] = []
    for idx, (tid, title_vi) in enumerate(chapters):
        st = by_code.get(tid)
        if st is not None:
            mastery = int(max(5, min(100, round(((st.theta - 600.0) / 1600.0) * 100.0))))
        else:
            mastery = 25
        q_count = 3 + (1 if idx == 0 else 0)
        topics_out.append({
            'topicId': tid,
            'titleVi': title_vi,
            'masteryPercent': mastery,
            'isRecommendedWeak': mastery < 55 and idx < 2,
            'questionCount': q_count,
        })

    if topics_out:
        weakest = min(topics_out, key=lambda x: x['masteryPercent'])
        for t in topics_out:
            t['isRecommendedWeak'] = t['topicId'] == weakest['topicId']

    return {
        'grade': int(g),
        'subjectCode': subj,
        'subjectLabelVi': SUBJECT_LABELS_VI[subj],
        'topics': topics_out,
    }


def _get_or_create_progress(db: Session, user_id: str) -> UserGameProgress:
    row = db.get(UserGameProgress, user_id)
    if row is None:
        row = UserGameProgress(user_id=user_id, claimed_quests_json='[]')
        db.add(row)
        db.flush()
    return row


def _get_or_create_wallet(db: Session, user_id: str) -> UserWallet:
    w = db.get(UserWallet, user_id)
    if w is None:
        w = UserWallet(user_id=user_id, coins=30, break_tickets=0)
        db.add(w)
        db.flush()
    return w


def _compute_user_stats(db: Session, user_id: str) -> dict[str, int]:
    now = utc_now()
    week_ago = now - timedelta(days=7)
    month_ago = now - timedelta(days=30)

    attempts_week = db.scalar(
        select(func.count(Attempt.id))
        .join(AlarmSession, Attempt.session_id == AlarmSession.id)
        .where(
            AlarmSession.user_id == user_id,
            Attempt.created_at >= week_ago,
        )
    ) or 0
    correct_week = db.scalar(
        select(func.count(Attempt.id))
        .join(AlarmSession, Attempt.session_id == AlarmSession.id)
        .where(
            AlarmSession.user_id == user_id,
            Attempt.created_at >= week_ago,
            Attempt.grade_status == 'correct',
        )
    ) or 0
    xp_week = db.scalar(
        select(func.coalesce(func.sum(XpLedger.delta), 0)).where(
            XpLedger.user_id == user_id,
            XpLedger.created_at >= week_ago,
        )
    ) or 0
    xp_month = db.scalar(
        select(func.coalesce(func.sum(XpLedger.delta), 0)).where(
            XpLedger.user_id == user_id,
            XpLedger.created_at >= month_ago,
        )
    ) or 0
    focus_week = db.scalar(
        select(func.count(FocusShiftSession.id)).where(
            FocusShiftSession.user_id == user_id,
            FocusShiftSession.state == 'completed',
        )
    ) or 0
    wake_days_week = db.scalar(
        select(func.count(AlarmSession.id)).where(
            AlarmSession.user_id == user_id,
            AlarmSession.created_at >= week_ago,
        )
    ) or 0

    prog = _get_or_create_progress(db, user_id)
    streak_est = min(30, max(int(wake_days_week), 1 if int(attempts_week) > 0 else 0))

    return {
        'attemptsWeek': int(attempts_week),
        'correctWeek': int(correct_week),
        'xpWeek': int(xp_week),
        'xpMonth': int(xp_month),
        'focusCompleted': int(focus_week) + int(prog.focus_sessions_completed or 0),
        'streakDays': int(streak_est),
        'bossWins': int(prog.boss_wins or 0),
        'bestCombo': int(prog.best_combo or 0),
    }


def _evaluate_titles(stats: dict[str, int], equipped_id: str | None) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    unlock_map = {
        'sao_binh_minh': stats['streakDays'] >= 3,
        'chien_than_de': stats['correctWeek'] >= 5,
        'sat_thu_lo_hong': stats['bossWins'] >= 1,
        'hoc_ba_binh_minh': stats['xpMonth'] >= 300,
        'ngon_lua_bat_diet': stats['streakDays'] >= 7,
        'chinh_phuc_459': stats['bossWins'] >= 3,
    }
    weekly: list[dict[str, Any]] = []
    monthly: list[dict[str, Any]] = []
    for td in TITLE_DEFINITIONS:
        unlocked = bool(unlock_map.get(td['titleId'], False))
        item = {
            'titleId': td['titleId'],
            'nameVi': td['nameVi'],
            'period': td['period'],
            'conditionVi': td['conditionVi'],
            'unlocked': unlocked,
            'equipped': bool(unlocked and equipped_id == td['titleId']),
        }
        if td['period'] == 'weekly':
            weekly.append(item)
        else:
            monthly.append(item)
    return weekly, monthly


def get_story_and_quests(db: Session, *, user_id: str) -> dict[str, Any]:
    prog = _get_or_create_progress(db, user_id)
    wallet = _get_or_create_wallet(db, user_id)
    stats = _compute_user_stats(db, user_id)
    claimed = set(json.loads(prog.claimed_quests_json or '[]'))

    eq = db.get(UserEquippedTitle, user_id)
    equipped_obj = (
        {'titleId': eq.title_id, 'nameVi': eq.title_name_vi, 'period': eq.period}
        if eq is not None
        else None
    )

    chapters = [
        {
            'chapterId': 'ch1_clock_459',
            'order': 1,
            'titleVi': 'Chương 1: Chiếc đồng hồ 4:59',
            'summaryVi': 'Khôi mở quán lúc bình minh, mời bạn giữ nhịp học đều thay vì thức khuya.',
            'speakerId': 'khoi',
            'quoteVi': '4:59 rồi — mình cùng mở ca học đầu tiên thật tỉnh táo nhé.',
            'unlocked': True,
            'progressPercent': 100,
            'requirementVi': 'Mở khóa sẵn khi vào quán',
        },
        {
            'chapterId': 'ch2_minh_k04',
            'order': 2,
            'titleVi': 'Chương 2: Sổ tay K.04 của Minh',
            'summaryVi': 'Minh ghi lại chuyên đề dễ nhầm để triệu hồi Boss đúng phần bạn cần phá giáp.',
            'speakerId': 'minh',
            'quoteVi': 'Mỗi lần sửa được lỗi cũ là một lần mở thêm trang mới trong sổ K.04.',
            'unlocked': stats['bossWins'] >= 1,
            'progressPercent': min(100, stats['bossWins'] * 100),
            'requirementVi': 'Hạ 1 Boss môn học',
        },
        {
            'chapterId': 'ch3_linh_room',
            'order': 3,
            'titleVi': 'Chương 3: Bí mật phòng ôn Linh',
            'summaryVi': 'Linh tách bài khó thành gợi ý nhỏ để bạn tự suy luận và nhớ lâu hơn.',
            'speakerId': 'linh',
            'quoteVi': 'Viết điều kiện trước, giải từng bước sau — khó mấy cũng gỡ ra được.',
            'unlocked': stats['streakDays'] >= 3,
            'progressPercent': min(100, int((stats['streakDays'] / 3.0) * 100)),
            'requirementVi': 'Đạt chuỗi 3 ngày học liên tiếp',
        },
        {
            'chapterId': 'ch4_dawn_500',
            'order': 4,
            'titleVi': 'Chương 4: Ánh sáng bình minh 5:00',
            'summaryVi': 'Bảo cùng nhóm học vượt vòng lặp trì hoãn và đón kỳ thi thật tự tin.',
            'speakerId': 'bao',
            'quoteVi': 'Mỗi ngày tiến thêm một chút là chiếc đồng hồ đã sang 5:00!',
            'unlocked': stats['bossWins'] >= 3 and stats['streakDays'] >= 7,
            'progressPercent': min(100, int(((min(stats['bossWins'], 3) / 3.0) + (min(stats['streakDays'], 7) / 7.0)) * 50)),
            'requirementVi': 'Hạ 3 Boss và chuỗi 7 ngày',
        },
    ]

    quests = [
        {
            'questId': 'daily_boss_1',
            'period': 'daily',
            'titleVi': 'Hạ 1 Boss chuyên đề hôm nay',
            'progress': min(1, stats['bossWins']),
            'target': 1,
            'rewardCoins': 20,
            'rewardTitleId': 'sat_thu_lo_hong',
            'claimed': 'daily_boss_1' in claimed,
        },
        {
            'questId': 'daily_correct_3',
            'period': 'daily',
            'titleVi': 'Trả lời đúng 3 câu ôn tập',
            'progress': min(3, stats['correctWeek']),
            'target': 3,
            'rewardCoins': 15,
            'rewardTitleId': None,
            'claimed': 'daily_correct_3' in claimed,
        },
        {
            'questId': 'weekly_boss_3',
            'period': 'weekly',
            'titleVi': 'Đánh bại 3 Boss trong tuần',
            'progress': min(3, stats['bossWins']),
            'target': 3,
            'rewardCoins': 50,
            'rewardTitleId': 'chinh_phuc_459',
            'claimed': 'weekly_boss_3' in claimed,
        },
        {
            'questId': 'weekly_streak_3',
            'period': 'weekly',
            'titleVi': 'Giữ nhịp học 3 ngày trong tuần',
            'progress': min(3, stats['streakDays']),
            'target': 3,
            'rewardCoins': 35,
            'rewardTitleId': 'sao_binh_minh',
            'claimed': 'weekly_streak_3' in claimed,
        },
    ]

    return {
        'chapters': chapters,
        'quests': quests,
        'equippedTitle': equipped_obj,
        'coins': int(wallet.coins),
        'bossWins': int(prog.boss_wins or 0),
        'bestCombo': int(prog.best_combo or 0),
    }


def claim_quest_reward(db: Session, *, user_id: str, quest_id: str) -> dict[str, Any]:
    story = get_story_and_quests(db, user_id=user_id)
    target_q = next((q for q in story['quests'] if q['questId'] == quest_id), None)
    if target_q is None:
        return {'claimed': False, 'rewardCoins': 0, 'totalCoins': story['coins'], 'messageVi': 'Không tìm thấy nhiệm vụ này.'}
    if target_q['claimed']:
        return {'claimed': True, 'rewardCoins': 0, 'totalCoins': story['coins'], 'messageVi': 'Bạn đã nhận thưởng nhiệm vụ này rồi.'}
    if int(target_q['progress']) < int(target_q['target']):
        return {
            'claimed': False,
            'rewardCoins': 0,
            'totalCoins': story['coins'],
            'messageVi': 'Bạn hãy hoàn thành mục tiêu nhiệm vụ trước khi nhận thưởng nhé.',
        }

    prog = _get_or_create_progress(db, user_id)
    wallet = _get_or_create_wallet(db, user_id)
    claimed = json.loads(prog.claimed_quests_json or '[]')
    if quest_id not in claimed:
        claimed.append(quest_id)
    prog.claimed_quests_json = json.dumps(claimed)
    reward = int(target_q['rewardCoins'])
    wallet.coins = int(wallet.coins) + reward
    db.add(
        WalletLedger(
            user_id=user_id,
            idempotency_key=f'quest_claim:{user_id}:{quest_id}',
            currency='coins',
            delta=reward,
            reason='quest_completed',
            source_type='quest',
            source_id=quest_id,
        )
    )
    db.flush()
    return {
        'claimed': True,
        'rewardCoins': reward,
        'totalCoins': int(wallet.coins),
        'messageVi': f'Nhận thành công +{reward} Xu từ nhiệm vụ "{target_q["titleVi"]}"!',
    }


def _select_boss_phase(hp_ratio: float, current_phase: str) -> str:
    if hp_ratio <= 0.0:
        return 'DEFEATED'
    if current_phase in _HP_HYSTERESIS:
        lo, hi = _HP_HYSTERESIS[current_phase]
        if lo <= hp_ratio <= hi:
            return current_phase
    if hp_ratio > 0.75:
        return 'PROBE'
    if hp_ratio > 0.45:
        return 'PRESSURE'
    if hp_ratio > 0.20:
        return 'COUNTER_WEAKNESS'
    return 'FINAL_OVERDRIVE'


def _build_boss_question_pool(subject_code: str, topic_id: str | None) -> list[dict[str, Any]]:
    subj = subject_code.upper()
    pool: list[dict[str, Any]] = []
    for q in _EXTRA_BOSS_QUESTIONS.get(subj, []):
        pool.append(dict(q))
    for q in CURATED_MULTI_FORMAT_QUESTIONS:
        if str(q.get('subjectCode') or '').upper() == subj:
            pool.append({
                'questionId': q['questionId'],
                'subjectCode': subj,
                'topicId': q.get('topicId', ''),
                'topicTitleVi': q.get('topicTitleVi', 'Chuyên đề trọng tâm'),
                'questionFormat': q.get('questionFormat', 'multiple_choice'),
                'stem': q.get('prompt', ''),
                'options': q.get('options'),
                'correctIndex': q.get('correctIndex'),
                'statements': q.get('statements'),
                'shortAnswerCanonical': q.get('shortAnswerCanonical'),
                'acceptedAnswers': q.get('acceptedAnswers'),
                'hintVi': q.get('hintVi', 'Đọc kỹ dữ kiện đề bài trước khi trả lời.'),
                'explanationVi': q.get('explanationVi', 'Kiểm tra lại công thức cốt lõi của chương.'),
                'diagramSpec': q.get('diagramSpec'),
            })
    if not pool:
        # Không bao giờ để trống kể cả với môn chưa có câu riêng
        label = SUBJECT_LABELS_VI.get(subj, 'môn học')
        pool.append({
            'questionId': f'boss_gen_{subj.lower()}_01',
            'subjectCode': subj,
            'topicId': topic_id or 'tong_hop',
            'topicTitleVi': f'Ôn trọng tâm {label}',
            'questionFormat': 'multiple_choice',
            'stem': f'Khi bắt đầu ca ôn {label}, cách học nào giúp nhớ sâu và tránh học vẹt tốt nhất?',
            'options': [
                'Tự giải lại từng bước rồi đối chiếu lỗi sai',
                'Chỉ đọc lướt đáp án từ đầu đến cuối',
                'Học dồn sau nửa đêm không nghỉ',
                'Bỏ qua phần khái niệm cơ bản',
            ],
            'correctIndex': 0,
            'hintVi': 'Nhớ lại phương pháp tự truy xuất kiến thức và sửa lỗi ngay sau khi làm.',
            'explanationVi': 'Chủ động giải từng bước và ghi lại lỗi sai giúp não củng cố trí nhớ dài hạn tốt hơn đọc thụ động.',
        })
    if topic_id:
        matched = [q for q in pool if q.get('topicId') == topic_id]
        others = [q for q in pool if q.get('topicId') != topic_id]
        pool = matched + others
    return pool


def _public_question(q: dict[str, Any], turn_index: int) -> dict[str, Any]:
    fmt = str(q.get('questionFormat') or 'multiple_choice')
    diff_label = ['Khởi động', 'Vừa sức', 'Nâng cao', 'Chinh phục'][min(3, turn_index // 2)]
    out: dict[str, Any] = {
        'questionId': q['questionId'],
        'questionFormat': fmt,
        'stem': q.get('stem', ''),
        'topicTitleVi': q.get('topicTitleVi', 'Chuyên đề trọng tâm'),
        'difficultyLabelVi': diff_label,
        'diagramSpec': q.get('diagramSpec'),
    }
    if fmt == 'multiple_choice':
        out['options'] = list(q.get('options') or [])
    elif fmt == 'true_false':
        out['statements'] = [
            {'key': s['key'], 'textVi': s['textVi']}
            for s in (q.get('statements') or [])
        ]
    else:
        out['shortAnswerHint'] = 'Điền đáp số ngắn gọn (tối đa 4 ký tự).'
    return out


def _intent_for_phase(phase: str, subj_label: str, weak_topic: str) -> str:
    if phase == 'DEFEATED':
        return 'Boss đã gục ngã! Bạn đã mở được rương thưởng của quán.'
    if phase == 'STAGGERED':
        return 'Boss đang choáng sau chuỗi 3 câu đúng! Trả lời đúng lượt này để gây sát thương x1,5.'
    if phase == 'FINAL_OVERDRIVE':
        return f'Boss tung đòn cuồng nộ cuối trận ({subj_label})! Giữ bình tĩnh trả lời chắc chắn để kết liễu.'
    if phase == 'COUNTER_WEAKNESS':
        return f'Boss đang tụ lực nhắm vào chuyên đề "{weak_topic}" — trả lời đúng để phản đòn!'
    if phase == 'PRESSURE':
        return f'Boss tăng nhịp ép thời gian ở môn {subj_label}. Đọc kỹ từng dữ kiện trước khi chọn.'
    return 'Boss đang thăm dò nhịp làm bài. Trả lời đúng 3 câu liên tiếp để làm Boss choáng!'


def start_boss_battle(
    db: Session,
    *,
    user_id: str,
    grade: str | int = '12',
    subject_code: str = 'TOAN',
    topic_id: str | None = None,
) -> dict[str, Any]:
    subj = str(subject_code or 'TOAN').strip().upper()
    if subj not in SUBJECT_LABELS_VI:
        subj = 'TOAN'
    boss_info = SUBJECT_BOSS_ROSTER[subj]
    pool = _build_boss_question_pool(subj, topic_id)
    first_q = pool[0]
    weak_topic = str(first_q.get('topicTitleVi') or 'Chuyên đề trọng tâm')
    battle_id = f'bt_{uuid.uuid4().hex[:12]}'

    state = {
        'battleId': battle_id,
        'grade': int(_norm_grade(grade)),
        'subjectCode': subj,
        'topicId': topic_id or '',
        'boss': {
            'bossId': boss_info['bossId'],
            'nameVi': boss_info['nameVi'],
            'subjectCode': subj,
            'hp': 100,
            'maxHp': 100,
            'phase': 'PROBE',
            'phaseLabelVi': PHASE_LABELS_VI['PROBE'],
            'intentVi': _intent_for_phase('PROBE', SUBJECT_LABELS_VI[subj], weak_topic),
            'intentTargetTopicVi': weak_topic,
            'isStaggered': False,
        },
        'player': {
            'hp': 100,
            'maxHp': 100,
            'combo': 0,
            'shieldActive': False,
            'boostActive': False,
            'items': [dict(it) for it in CAFE_ITEMS_DEF],
        },
        'turnIndex': 1,
        'usedIds': [first_q['questionId']],
        'currentQuestion': first_q,
        'status': 'active',
    }
    prog = _get_or_create_progress(db, user_id)
    prog.boss_attempts = int(prog.boss_attempts or 0) + 1
    prog.active_battle_json = json.dumps(state, ensure_ascii=False)
    db.flush()

    return {
        'battleId': battle_id,
        'boss': state['boss'],
        'player': state['player'],
        'question': _public_question(first_q, 1),
        'turnIndex': 1,
    }


def use_boss_battle_item(
    db: Session,
    *,
    user_id: str,
    battle_id: str,
    item_id: str,
) -> dict[str, Any]:
    prog = _get_or_create_progress(db, user_id)
    if not prog.active_battle_json:
        return {'ok': False, 'messageVi': 'Không tìm thấy trận Boss đang mở.'}
    state = json.loads(prog.active_battle_json)
    if state.get('battleId') != battle_id or state.get('status') != 'active':
        return {'ok': False, 'messageVi': 'Trận Boss này đã kết thúc.'}

    player = state['player']
    item = next((i for i in player['items'] if i['itemId'] == item_id), None)
    if item is None or int(item['count']) <= 0:
        return {
            'ok': False,
            'messageVi': 'Vật phẩm này đã dùng hết trong trận.',
            'boss': state['boss'],
            'player': player,
        }

    item['count'] = int(item['count']) - 1
    hint_vi: str | None = None
    msg = 'Đã dùng vật phẩm thành công!'
    if item_id == 'tra_dao_tinh_tao':
        player['hp'] = min(player['maxHp'], int(player['hp']) + 20)
        msg = 'Trà đào tỉnh táo giúp bạn hồi +20 HP và giữ nhịp bình tĩnh.'
    elif item_id == 'khien_binh_minh':
        player['shieldActive'] = True
        msg = 'Khiên bình minh đã bật! Lần trả lời sai kế tiếp sẽ không bị trừ HP hay đứt chuỗi.'
    elif item_id == 'goi_y_linh':
        hint_vi = str(state['currentQuestion'].get('hintVi') or 'Hãy kiểm tra lại điều kiện và công thức chính.')
        msg = f'Gợi ý của Linh: {hint_vi}'
    elif item_id == 'pha_giap_minh':
        player['boostActive'] = True
        msg = 'Phá giáp K.04 đã sẵn sàng! Câu trả lời đúng tiếp theo gây x1,5 sát thương lên Boss.'

    prog.active_battle_json = json.dumps(state, ensure_ascii=False)
    db.flush()
    return {
        'ok': True,
        'messageVi': msg,
        'hintVi': hint_vi,
        'boss': state['boss'],
        'player': player,
    }


def _check_answer_correct(q: dict[str, Any], payload: dict[str, Any]) -> bool:
    fmt = str(q.get('questionFormat') or 'multiple_choice')
    if fmt == 'multiple_choice':
        chosen = payload.get('chosenOptionIndex')
        return isinstance(chosen, int) and chosen == int(q.get('correctIndex', -1))
    if fmt == 'true_false':
        choices = payload.get('trueFalseChoices') or []
        stmts = q.get('statements') or []
        if len(choices) != len(stmts):
            return False
        return all(bool(choices[i]) == bool(stmts[i].get('isTrue')) for i in range(len(stmts)))
    raw = str(payload.get('shortAnswerText') or '').strip().replace(' ', '').replace('.', ',')
    accepted = [str(a).strip().replace(' ', '').replace('.', ',') for a in (q.get('acceptedAnswers') or [q.get('shortAnswerCanonical', '')])]
    return bool(raw) and raw in accepted


def submit_boss_answer(
    db: Session,
    *,
    user_id: str,
    battle_id: str,
    payload: dict[str, Any],
) -> dict[str, Any]:
    prog = _get_or_create_progress(db, user_id)
    if not prog.active_battle_json:
        return {'error': 'Trận Boss chưa được khởi tạo.'}
    state = json.loads(prog.active_battle_json)
    if state.get('battleId') != battle_id or state.get('status') != 'active':
        return {'error': 'Trận Boss này đã kết thúc.'}

    cur_q = state['currentQuestion']
    req_qid = str(payload.get('questionId') or cur_q['questionId']).strip()
    answered_ids = list(state.get('answeredQuestionIds') or [])
    if req_qid != cur_q['questionId'] or req_qid in answered_ids:
        return {
            'error': 'Câu hỏi này đã được chốt trước đó. Bạn làm câu tiếp theo nhé.',
            'duplicateBlocked': True,
        }
    answered_ids.append(cur_q['questionId'])
    state['answeredQuestionIds'] = answered_ids

    raw_elapsed = payload.get('elapsedMs')
    rapid_guess = False
    if raw_elapsed is not None:
        try:
            rapid_guess = int(raw_elapsed) < 1800
        except (TypeError, ValueError):
            rapid_guess = False

    is_correct = _check_answer_correct(cur_q, payload)
    boss = state['boss']
    player = state['player']
    subj = state['subjectCode']
    subj_label = SUBJECT_LABELS_VI.get(subj, 'môn học')

    dmg_to_boss = 0
    dmg_to_player = 0
    if is_correct:
        if rapid_guess:
            dmg_to_boss = 12
            boss['hp'] = max(0, int(boss['hp']) - dmg_to_boss)
            player['boostActive'] = False
        else:
            player['combo'] = int(player['combo']) + 1
            prog.best_combo = max(int(prog.best_combo or 0), int(player['combo']))
            base = 34
            combo_mult = 1.0 + min(0.5, max(0, int(player['combo']) - 1) * 0.15)
            stagger_mult = 1.5 if boss['isStaggered'] else 1.0
            boost_mult = 1.5 if player['boostActive'] else 1.0
            dmg_to_boss = int(round(base * combo_mult * stagger_mult * boost_mult))
            boss['hp'] = max(0, int(boss['hp']) - dmg_to_boss)
            player['boostActive'] = False
    else:
        if player['shieldActive']:
            player['shieldActive'] = False
            dmg_to_player = 0
        else:
            player['combo'] = 0
            dmg_to_player = 20 if boss['phase'] in ('COUNTER_WEAKNESS', 'FINAL_OVERDRIVE') else 15
            player['hp'] = max(0, int(player['hp']) - dmg_to_player)

    reward_summary: dict[str, Any] | None = None
    next_q_public: dict[str, Any] | None = None
    if boss['hp'] <= 0:
        state['status'] = 'victory'
        boss['phase'] = 'DEFEATED'
        boss['phaseLabelVi'] = PHASE_LABELS_VI['DEFEATED']
        boss['isStaggered'] = False
        boss['intentVi'] = _intent_for_phase('DEFEATED', subj_label, boss['intentTargetTopicVi'])
        prog.boss_wins = int(prog.boss_wins or 0) + 1
        wallet = _get_or_create_wallet(db, user_id)
        wallet.coins = int(wallet.coins) + 25
        db.add(
            XpLedger(
                user_id=user_id,
                source_type='boss_battle',
                source_id=battle_id,
                reason='boss_defeated',
                delta=45,
            )
        )
        unlocked_title_vi = 'Sát Thủ Lỗ Hổng' if prog.boss_wins == 1 else ('Chinh Phục 4:59' if prog.boss_wins == 3 else None)
        reward_summary = {'coins': 25, 'xp': 45, 'unlockedTitleVi': unlocked_title_vi}
    elif player['hp'] <= 0:
        state['status'] = 'defeat'
        boss['intentVi'] = 'Bạn đã hết năng lượng trong lượt này. Nghỉ chút, uống ngụm nước rồi thử lại nhé!'
    else:
        if player['combo'] > 0 and player['combo'] % 3 == 0 and not boss['isStaggered']:
            next_phase = 'STAGGERED'
            boss['isStaggered'] = True
        else:
            next_phase = _select_boss_phase(boss['hp'] / max(1, boss['maxHp']), boss['phase'] if boss['phase'] != 'STAGGERED' else 'PRESSURE')
            boss['isStaggered'] = False
        boss['phase'] = next_phase
        boss['phaseLabelVi'] = PHASE_LABELS_VI[next_phase]
        boss['intentVi'] = _intent_for_phase(next_phase, subj_label, boss['intentTargetTopicVi'])

        state['turnIndex'] = int(state['turnIndex']) + 1
        pool = _build_boss_question_pool(subj, state.get('topicId') or None)
        unused = [q for q in pool if q['questionId'] not in state['usedIds']]
        next_q = unused[0] if unused else pool[state['turnIndex'] % len(pool)]
        state['usedIds'].append(next_q['questionId'])
        state['currentQuestion'] = next_q
        next_q_public = _public_question(next_q, state['turnIndex'])

    prog.active_battle_json = json.dumps(state, ensure_ascii=False)
    db.flush()
    return {
        'isCorrect': is_correct,
        'damageToBoss': dmg_to_boss,
        'damageToPlayer': dmg_to_player,
        'explanationVi': str(cur_q.get('explanationVi') or 'Xem lại công thức trọng tâm của chương này nhé.'),
        'nextBoss': boss,
        'nextPlayer': player,
        'nextQuestion': next_q_public,
        'status': state['status'],
        'rewardSummary': reward_summary,
    }


def get_leaderboards_hub(
    db: Session,
    *,
    user_id: str,
    period: str = 'weekly',
    subject_code: str = 'TOAN',
) -> dict[str, Any]:
    norm_period = period.strip().lower()
    if norm_period not in {'weekly', 'monthly', 'streak', 'boss', 'subject'}:
        norm_period = 'weekly'
    subj = str(subject_code or 'TOAN').strip().upper()
    if subj not in SUBJECT_LABELS_VI:
        subj = 'TOAN'

    users = list(db.scalars(select(User).limit(50)).all())
    rows: list[dict[str, Any]] = []
    for u in users:
        st = _compute_user_stats(db, u.id)
        eq = db.get(UserEquippedTitle, u.id)
        if norm_period == 'weekly':
            score = st['xpWeek'] + st['correctWeek'] * 10
            badge_vi = f"{score} điểm tuần"
        elif norm_period == 'monthly':
            score = st['xpMonth'] + st['bossWins'] * 40
            badge_vi = f"{score} điểm tháng"
        elif norm_period == 'streak':
            score = st['streakDays']
            badge_vi = f"Chuỗi {score} ngày"
        elif norm_period == 'boss':
            score = st['bossWins']
            badge_vi = f"{score} Boss đã hạ"
        else:
            ts = db.scalar(
                select(func.coalesce(func.avg(AdaptiveTopicState.theta), 1000.0)).where(
                    AdaptiveTopicState.user_id == u.id,
                    AdaptiveTopicState.subject_code == subj,
                )
            )
            score = int(round(max(0.0, min(100.0, ((float(ts or 1000.0) - 600.0) / 1600.0) * 100.0))))
            badge_vi = f"{score}% độ vững"
        rows.append({
            'userId': u.id,
            'alias': u.alias or 'Học sinh',
            'score': int(score),
            'badgeLabelVi': badge_vi,
            'isSelf': u.id == user_id,
            'equippedTitleVi': eq.title_name_vi if eq is not None else None,
        })

    rows.sort(key=lambda r: (-r['score'], not r['isSelf'], r['alias']))
    entries = []
    for idx, r in enumerate(rows[:20], start=1):
        entries.append({'rank': idx, **r})

    my_stats = _compute_user_stats(db, user_id)
    my_eq = db.get(UserEquippedTitle, user_id)
    eq_id = my_eq.title_id if my_eq is not None else None
    weekly_titles, monthly_titles = _evaluate_titles(my_stats, eq_id)

    note = (
        'Bảng xếp hạng tổng hợp từ thành tích thật của các bạn học trong quán.'
        if len(entries) >= 3
        else 'Cộng đồng đang mở rộng — hoàn thành thêm bài ôn và Boss để vươn lên đầu bảng!'
    )

    return {
        'period': norm_period,
        'subjectCode': subj,
        'entries': entries,
        'weeklyTitles': weekly_titles,
        'monthlyTitles': monthly_titles,
        'equippedTitleId': eq_id,
        'communityNoteVi': note,
    }


def equip_user_title(db: Session, *, user_id: str, title_id: str) -> dict[str, Any]:
    td = next((t for t in TITLE_DEFINITIONS if t['titleId'] == title_id), None)
    if td is None:
        return {'equippedTitleId': None, 'equippedTitleVi': None, 'messageVi': 'Không tìm thấy danh hiệu.'}
    stats = _compute_user_stats(db, user_id)
    weekly, monthly = _evaluate_titles(stats, title_id)
    found = next((x for x in weekly + monthly if x['titleId'] == title_id), None)
    if found is None or not found['unlocked']:
        return {
            'equippedTitleId': None,
            'equippedTitleVi': None,
            'messageVi': f'Bạn chưa mở khóa danh hiệu "{td["nameVi"]}" ({td["conditionVi"]}).',
        }
    eq = db.get(UserEquippedTitle, user_id)
    if eq is None:
        eq = UserEquippedTitle(
            user_id=user_id,
            title_id=td['titleId'],
            title_name_vi=td['nameVi'],
            period=td['period'],
        )
        db.add(eq)
    else:
        eq.title_id = td['titleId']
        eq.title_name_vi = td['nameVi']
        eq.period = td['period']
        eq.equipped_at = utc_now()
    db.flush()
    return {
        'equippedTitleId': eq.title_id,
        'equippedTitleVi': eq.title_name_vi,
        'messageVi': f'Đã đeo danh hiệu "{eq.title_name_vi}"!',
    }
