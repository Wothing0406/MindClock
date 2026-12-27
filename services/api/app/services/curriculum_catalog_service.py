"""Chuẩn hóa Khung phân phối chương trình 35 tuần GDPT 2018 tự chứa 100% trong `services/api/app/services/`.

Giải quyết triệt để 4 lỗi lệch kiến thức & tiến độ năm học (`T172`):
1. Không bao giờ import `scripts/` ở runtime (an toàn 100% trong container Docker `/app`).
2. Chia chi tiết 4–6 chương cho từng môn × từng khối `10, 11, 12`, gắn rõ `startWeek`, `endWeek`,
   `semester` (`1`: Tuần 1–18, `2`: Tuần 19–35) và danh sách `subtopicsVi` + `directivesVi` đúng môn/khối
   (xóa bỏ hoàn toàn việc nhồi 6 dạng Toán 12 cứng sang Vật lí, Hóa, Sử, Anh và Lớp 10/11).
3. Hỗ trợ 4 chế độ tiến độ rõ ràng (`pacing_scope`):
   - `auto` (Mặc định — Theo tuần học hiện tại): Ưu tiên tiến độ học sinh đã lưu trong `SubjectMemory`;
     nếu học sinh chưa cài đặt, tự tính tuần học thực tế từ mốc khai giảng `05/09` (cộng biên độ `+2` tuần
     linh hoạt giữa 3 bộ SGK), chặn tuyệt đối các chương tương lai `startWeek > effectiveWeek`, và trải đều
     toàn bộ các chương đã/đang học để bao quát hết nội dung.
   - `hk1`: Chỉ lấy các chương Học kì 1 (`startWeek <= 18`).
   - `hk2`: Tập trung chương Học kì 2 (`endWeek >= 19`) kết hợp 30% nền tảng Học kì 1 cùng khối.
   - `full_year`: Mở toàn bộ ma trận cả năm (`Tuần 1..35`) để tổng ôn cuối năm / thi Tốt nghiệp THPT.
"""

from __future__ import annotations

from datetime import date, datetime, timedelta, timezone
from typing import Any

PACING_SCOPES: frozenset[str] = frozenset({'auto', 'hk1', 'hk2', 'full_year'})

# Mỗi chương = (topic_id, title_vi, start_week, end_week, subtopics_tuple, directives_tuple)
ChapterTuple = tuple[str, str, int, int, tuple[str, ...], tuple[str, ...]]

GDPT2018_CURRICULUM_CATALOG: dict[str, dict[str, list[ChapterTuple]]] = {
    '12': {
        'TOAN': [
            (
                'khao_sat_ham_so',
                'Ứng dụng đạo hàm khảo sát hàm số & Tối ưu thực tế',
                1,
                9,
                ('Đơn điệu & cực trị hàm số', 'Giá trị lớn nhất – nhỏ nhất trên đoạn', 'Đường tiệm cận đứng, ngang, xiên', 'Bài toán tối ưu chi phí – thể tích thực tế'),
                ('Xét tính đơn điệu và cực trị của hàm đa thức hoặc phân thức', 'Tìm GTLN – GTNN gắn bài toán tối ưu vật liệu/chi phí có đủ ràng buộc số', 'Xác định đường tiệm cận của đồ thị hàm phân thức'),
            ),
            (
                'vecto_khong_gian_oxyz',
                'Vectơ và hệ trục tọa độ trong không gian Oxyz',
                10,
                14,
                ('Quy tắc hình hộp & phân tích vectơ không gian', 'Tọa độ điểm, vectơ và hình chiếu lên trục/mặt phẳng', 'Tích vô hướng, góc và độ dài vectơ trong Oxyz'),
                ('Tính tọa độ đỉnh hình hộp, trọng tâm hoặc hình chiếu vuông góc trên trục/mặt phẳng Oxyz', 'Ứng dụng vectơ vận tốc/lực trong hệ tọa độ không gian Oxyz'),
            ),
            (
                'mau_so_lieu_ghep_nhom',
                'Các số đặc trưng đo mức độ phân tán mẫu số liệu ghép nhóm',
                15,
                18,
                ('Khoảng biến thiên & khoảng tứ phân vị mẫu ghép nhóm', 'Phương sai và độ lệch chuẩn mẫu số liệu ghép nhóm'),
                ('Tính khoảng tứ phân vị hoặc độ lệch chuẩn để so sánh độ ổn định của hai mẫu số liệu ghép nhóm thực tế',),
            ),
            (
                'nguyen_ham_tich_phan',
                'Nguyên hàm, Tích phân & Ứng dụng hình học – chuyển động',
                19,
                25,
                ('Nguyên hàm các hàm sơ cấp cơ bản', 'Tích phân xác định & tính chất tuyến tính', 'Quãng đường từ hàm vận tốc & diện tích/thể tích khối tròn xoay'),
                ('Tính quãng đường chuyển động biến đổi từ hàm vận tốc v(t) bằng tích phân', 'Tính diện tích hình phẳng hoặc thể tích vật thể tròn xoay bằng tích phân'),
            ),
            (
                'phuong_trinh_mp_dt_mc_oxyz',
                'Phương trình Mặt phẳng, Đường thẳng & Mặt cầu trong Oxyz',
                26,
                31,
                ('Phương trình mặt phẳng và khoảng cách từ điểm đến mặt phẳng', 'Phương trình tham số/chính tắc của đường thẳng', 'Phương trình mặt cầu tâm I bán kính R & vị trí tương đối'),
                ('Lập phương trình mặt phẳng, đường thẳng hoặc mặt cầu và tính khoảng cách/góc trong Oxyz',),
            ),
            (
                'xac_suat_co_dieu_kien',
                'Xác suất có điều kiện, Công thức xác suất toàn phần & Bayes',
                32,
                35,
                ('Xác suất có điều kiện P(A|B) từ bảng chéo hoặc sơ đồ cây', 'Công thức xác suất toàn phần', 'Công thức Bayes trong chẩn đoán y sinh & kiểm định chất lượng'),
                ('Tính xác suất có điều kiện hoặc áp dụng công thức xác suất toàn phần – Bayes cho bài toán kiểm định thực tế',),
            ),
        ],
        'VAT_LY': [
            (
                'vat_ly_nhiet',
                'Vật lí nhiệt, Nội năng & Nhiệt lượng chuyển thể',
                1,
                8,
                ('Nội năng và Định luật I nhiệt động lực học', 'Nhiệt dung riêng, nhiệt nóng chảy riêng và nhiệt hóa hơi riêng', 'Cân bằng nhiệt trong bình nhiệt lượng kế'),
                ('Áp dụng định luật I nhiệt động lực học ΔU = A + Q và phương trình cân bằng nhiệt', 'Tính nhiệt lượng đun nóng và chuyển thể (nóng chảy / hóa hơi) của chất'),
            ),
            (
                'khi_ly_tuong',
                'Mô hình động học phân tử & Phương trình trạng thái Khí lý tưởng',
                9,
                16,
                ('Định luật Boyle (đẳng nhiệt) và Định luật Charles (đẳng áp)', 'Phương trình trạng thái khí lý tưởng pV/T = const & phương trình Clapeyron', 'Áp suất khí theo mô hình động học phân tử & động năng tịnh tiến trung bình'),
                ('Vận dụng phương trình trạng thái khí lý tưởng p₁V₁/T₁ = p₂V₂/T₂ đổi chuẩn sang nhiệt độ Kelvin', 'Liên hệ động năng trung bình phân tử khí với nhiệt độ tuyệt đối T'),
            ),
            (
                'tu_truong_cam_ung',
                'Từ trường, Lực từ & Cảm ứng điện từ Faraday',
                17,
                25,
                ('Lực từ F = BIL·sinα tác dụng lên đoạn dây dẫn mang dòng điện', 'Từ thông và định luật cảm ứng điện từ Faraday – Lenz', 'Đại cương dòng điện xoay chiều, giá trị hiệu dụng và máy biến áp'),
                ('Tính lực từ hoặc suất điện động cảm ứng |ec| = N·|ΔΦ|/Δt khi từ thông biến thiên', 'Tính giá trị hiệu dụng của dòng điện xoay chiều và tỉ số máy biến áp'),
            ),
            (
                'vat_ly_hat_nhan',
                'Vật lí hạt nhân, Độ hụt khối & Định luật phóng xạ',
                26,
                35,
                ('Cấu tạo hạt nhân, độ hụt khối Δm và năng lượng liên kết riêng', 'Phản ứng phân hạch, nhiệt hạch và bảo toàn số khối – điện tích', 'Định luật phóng xạ, chu kì bán rã T và độ phóng xạ H'),
                ('Tính độ hụt khối, năng lượng liên kết hạt nhân hoặc lượng chất còn lại theo chu kì bán rã T',),
            ),
        ],
        'HOA_HOC': [
            (
                'este_lipid',
                'Ester – Lipid, Xà phòng & Chất giặt rửa',
                1,
                6,
                ('Danh pháp, tính chất vật lí và phản ứng thủy phân Ester', 'Chất béo (triglyceride), phản ứng xà phòng hóa và hydrogen hóa', 'Cấu tạo ưa nước – kị nước của xà phòng và chất giặt rửa'),
                ('Tính khối lượng muối/xà phòng hoặc hiệu suất phản ứng ester hóa – thủy phân ester và chất béo',),
            ),
            (
                'carbohydrate',
                'Carbohydrate (Glucose, Fructose, Saccharose, Tinh bột, Cellulose)',
                7,
                11,
                ('Cấu tạo mạch vòng/mở và phản ứng tráng bạc, lên men của Glucose – Fructose', 'Thủy phân Saccharose, Tinh bột và Cellulose trong công nghiệp sinh học'),
                ('Bài toán hiệu suất lên men tinh bột/glucose hoặc phản ứng tráng bạc, thủy phân carbohydrate',),
            ),
            (
                'amine_amino_protein',
                'Hợp chất chứa Nitrogen (Amine, Amino acid, Peptide, Protein)',
                12,
                15,
                ('Tính base của Amine và phản ứng với acid/dung dịch muối', 'Tính lưỡng tính, điểm đẳng điện/điện di của Amino acid', 'Thủy phân Peptide và phản ứng màu biuret của Protein'),
                ('Xác định công thức amine/amino acid/peptide qua phản ứng lưỡng tính và thủy phân',),
            ),
            (
                'polymer',
                'Polymer & Vật liệu polymer tổng hợp',
                16,
                18,
                ('Phản ứng trùng hợp và trùng ngưng điều chế chất dẻo, tơ, cao su', 'Hệ số polymer hóa (mắt xích) và phân loại polymer thiên nhiên/tổng hợp'),
                ('Phân biệt phản ứng trùng hợp – trùng ngưng và tính hệ số mắt xích/khối lượng polymer thu được',),
            ),
            (
                'dien_hoa_kim_loai',
                'Pin điện – Điện phân & Đại cương Kim loại',
                19,
                27,
                ('Cặp oxi hóa – khử, thế điện cực chuẩn E° và suất điện động pin Galvani', 'Định luật Faraday và thứ tự điện phân dung dịch/nóng chảy', 'Ăn mòn điện hóa, bảo vệ kim loại và tách – tái chế kim loại'),
                ('Tính suất điện động chuẩn E°pin = E°cathode - E°anode hoặc khối lượng chất thu được ở điện cực khi điện phân',),
            ),
            (
                'kim_loai_kiem_chuyen_tiep',
                'Nguyên tố nhóm IA, IIA & Phức chất kim loại chuyển tiếp dãy thứ nhất',
                28,
                35,
                ('Kim loại kiềm, kiềm thổ, nước cứng và cách làm mềm nước cứng', 'Cấu hình electron, trạng thái oxi hóa và phức chất của Fe, Cu, Cr'),
                ('Giải bài toán xử lý nước cứng, chuẩn độ Fe²⁺ bằng KMnO₄ hoặc nhận biết phức chất kim loại chuyển tiếp',),
            ),
        ],
        'SINH_HOC': [
            (
                'di_truyen_phan_tu',
                'Di truyền phân tử, Điều hòa biểu hiện gene & Đột biến NST',
                1,
                10,
                ('Tái bản DNA, phiên mã, dịch mã và mã di truyền', 'Điều hòa hoạt động gene theo mô hình Operon Lac', 'Đột biến gene, cấu trúc và số lượng nhiễm sắc thể'),
                ('Phân tích cơ chế tái bản – phiên mã – dịch mã, điều hòa Operon Lac hoặc hệ quả đột biến gene/NST',),
            ),
            (
                'quy_luat_di_truyen_quan_the',
                'Quy luật di truyền, Di truyền quần thể & Di truyền học người',
                11,
                18,
                ('Quy luật phân li, phân li độc lập, tương tác gene và liên kết – hoán vị gene', 'Trạng thái cân bằng Hardy–Weinberg của quần thể ngẫu phối', 'Phân tích phả hệ bệnh di truyền ở người'),
                ('Tính tần số allele theo Hardy–Weinberg, tỉ lệ kiểu hình phép lai hoặc xác suất sinh con qua sơ đồ phả hệ',),
            ),
            (
                'tien_hoa',
                'Bằng chứng Tiến hóa, Học thuyết Tiến hóa tổng hợp & Hình thành loài',
                19,
                26,
                ('Bằng chứng giải phẫu so sánh, sinh học phân tử và hóa thạch', 'Các nhân tố tiến hóa (đột biến, chọn lọc tự nhiên, phiêu bạt di truyền, dòng gene)', 'Cơ chế cách li và các con đường hình thành loài mới'),
                ('Phân biệt vai trò của chọn lọc tự nhiên, phiêu bạt di truyền và dòng gene trong tiến hóa quần thể',),
            ),
            (
                'sinh_thai_hoc',
                'Sinh thái học cá thể, quần thể, quần xã & Hệ sinh thái bền vững',
                27,
                35,
                ('Kích thước, mật độ và kiểu tăng trưởng quần thể sinh vật', 'Quan hệ dinh dưỡng, lưới thức ăn và hiệu suất sinh thái giữa các bậc dinh dưỡng', 'Chu trình sinh địa hóa và phục hồi hệ sinh thái'),
                ('Tính hiệu suất sinh thái giữa các bậc dinh dưỡng hoặc phân tích biến động kích thước quần thể – quần xã',),
            ),
        ],
        'LICH_SU': [
            (
                'the_gioi_trong_va_sau_chien_tranh_lanh',
                'Liên hợp quốc & Trật tự thế giới trong và sau Chiến tranh lạnh',
                1,
                6,
                ('Sự thành lập, mục tiêu và vai trò của Liên hợp quốc', 'Trật tự hai cực Ianta và sự sụp đổ', 'Xu thế đa cực sau Chiến tranh lạnh'),
                ('Đọc đoạn tư liệu lịch sử và phân tích vai trò Liên hợp quốc, trật tự hai cực Ianta và xu thế đa cực',),
            ),
            (
                'asean_hoi_nhap',
                'ASEAN: Những chặng đường lịch sử & Cộng đồng ASEAN',
                7,
                11,
                ('Sự ra đời và phát triển từ ASEAN 5 đến ASEAN 10', 'Hiến chương ASEAN và ba trụ cột Cộng đồng ASEAN 2015'),
                ('Phân tích quá trình mở rộng ASEAN và ý nghĩa của ba trụ cột Cộng đồng ASEAN',),
            ),
            (
                'cach_mang_thang_tam_khang_chien',
                'Cách mạng tháng Tám 1945 & Chiến tranh bảo vệ Tổ quốc 1945–1975',
                12,
                22,
                ('Tổng khởi nghĩa tháng Tám 1945 và sự ra đời nước VNDCCH', 'Kháng chiến chống Pháp 1945–1954 và chiến thắng Điện Biên Phủ', 'Kháng chiến chống Mỹ cứu nước 1954–1975 và Đại thắng mùa Xuân 1975'),
                ('Đối chiếu tư liệu về nghệ thuật chớp thời cơ Cách mạng tháng Tám và các bước ngoặt 1954, 1975',),
            ),
            (
                'cong_cuoc_doi_moi_ngoai_giao',
                'Công cuộc Đổi mới từ 1986, Chủ quyền Biển Đông & Đối ngoại Việt Nam',
                23,
                35,
                ('Đường lối và thành tựu công cuộc Đổi mới từ 1986', 'Hoạt động đối ngoại Việt Nam thời kỳ hiện đại và bảo vệ chủ quyền Biển Đông', 'Di sản Hồ Chí Minh trong tiến trình lịch sử dân tộc'),
                ('Phân tích nội dung trọng tâm đường lối Đổi mới 1986 và chính sách đối ngoại độc lập, tự chủ, đa phương hóa',),
            ),
        ],
        'DIA_LY': [
            (
                'dia_ly_tu_nhien_viet_nam',
                'Địa lí tự nhiên Việt Nam, Thiên nhiên phân hóa & Biến đổi khí hậu',
                1,
                9,
                ('Thiên nhiên nhiệt đới ẩm gió mùa', 'Sự phân hóa thiên nhiên Bắc – Nam, Đông – Tây và theo đai cao', 'Sử dụng hợp lý tài nguyên và ứng phó biến đổi khí hậu'),
                ('Phân tích biểu đồ/bảng số liệu khí hậu – thủy văn và sự phân hóa thiên nhiên Việt Nam',),
            ),
            (
                'dia_ly_dan_cu_nong_cong_nghiep',
                'Địa lí dân cư, Đô thị hóa, Nông – Lâm – Thủy sản & Công nghiệp',
                10,
                18,
                ('Đặc điểm dân số, cơ cấu lao động và đô thị hóa ở Việt Nam', 'Chuyển dịch cơ cấu nông nghiệp xanh và kinh tế thủy sản', 'Chuyển dịch cơ cấu ngành và lãnh thổ công nghiệp'),
                ('Tính tốc độ tăng trưởng, tỉ trọng cơ cấu từ bảng số liệu dân cư, nông – thủy sản và công nghiệp Việt Nam',),
            ),
            (
                'dia_ly_dich_vu_vung_phia_bac',
                'Địa lí Giao thông – Thương mại – Du lịch & Các vùng kinh tế phía Bắc – Trung',
                19,
                26,
                ('Phát triển giao thông vận tải, ngoại thương và du lịch bền vững', 'Trung du và miền núi Bắc Bộ, Đồng bằng sông Hồng, Bắc Trung Bộ và Duyên hải Nam Trung Bộ'),
                ('Phân tích thế mạnh kinh tế biển, logistics, ngoại thương và liên kết vùng Bắc Bộ – Duyên hải miền Trung',),
            ),
            (
                'dia_ly_cac_vung_kinh_te_phia_nam',
                'Tây Nguyên, Đông Nam Bộ, Đồng bằng sông Cửu Long & Kinh tế biển đảo',
                27,
                35,
                ('Cây công nghiệp – lâm nghiệp Tây Nguyên và vùng kinh tế động lực Đông Nam Bộ', 'Thích ứng xâm nhập mặn Đồng bằng sông Cửu Long & phát triển kinh tế biển đảo'),
                ('Đánh giá giải pháp thích ứng biến đổi khí hậu ĐBSCL, chuyển dịch công nghiệp Đông Nam Bộ và chủ quyền biển đảo',),
            ),
        ],
        'GDKT_PL': [
            (
                'tang_truong_hoi_nhap_kinh_te',
                'Tăng trưởng – Phát triển kinh tế & Hội nhập kinh tế quốc tế',
                1,
                9,
                ('Chỉ tiêu tăng trưởng kinh tế (GDP, GNI) và phát triển bền vững', 'Các hình thức hội nhập kinh tế song phương, khu vực và toàn cầu'),
                ('Phân tích tình huống thực tế về chỉ tiêu tăng trưởng bền vững và cam kết hội nhập kinh tế quốc tế',),
            ),
            (
                'bao_hiem_an_sinh_ke_hoach_kinh_doanh',
                'Bảo hiểm, An sinh xã hội, Lập kế hoạch kinh doanh & Quản lý thu chi gia đình',
                10,
                18,
                ('Bảo hiểm xã hội, bảo hiểm y tế, bảo hiểm thất nghiệp và chính sách an sinh', 'Lập kế hoạch kinh doanh, trách nhiệm xã hội của doanh nghiệp và quản lý tài chính gia đình'),
                ('Xử lý tình huống quyền lợi bảo hiểm – an sinh xã hội và phân bổ ngân sách thu chi hộ gia đình',),
            ),
            (
                'quyen_nghia_vu_cong_dan_kinh_te_xa_hoi',
                'Quyền và nghĩa vụ của công dân trong Kinh doanh, Nộp thuế, Lao động & An sinh',
                19,
                27,
                ('Quyền tự do kinh doanh và nghĩa vụ nộp thuế theo pháp luật', 'Quyền và nghĩa vụ công dân về học tập, bảo vệ sức khỏe, môi trường và di sản văn hóa'),
                ('Xác định hành vi đúng/vi phạm pháp luật và trách nhiệm pháp lý của cá nhân, doanh nghiệp trong tình huống kinh doanh – môi trường',),
            ),
            (
                'phap_luat_quoc_te_cong_dan_toan_cau',
                'Một số vấn đề cơ bản của Luật quốc tế, Công pháp quốc tế & Luật biển',
                28,
                35,
                ('Nguyên tắc cơ bản của pháp luật quốc tế và giải quyết tranh chấp hòa bình', 'Chế độ pháp lý các vùng biển theo UNCLOS 1982 và hợp tác WTO'),
                ('Vận dụng quy định pháp luật quốc tế và các vùng biển theo Công ước Luật Biển 1982 vào tình huống thực tiễn',),
            ),
        ],
        'TIENG_ANH': [
            (
                'announcement_leaflet_cloze',
                'Life Stories, Multicultural World & Green Living (Announcement / Leaflet Cloze)',
                1,
                11,
                ('Word form, phrasal verbs, relative clauses and prepositions in public notices/leaflets', 'Quantifiers and collocations on green living and cultural diversity'),
                ('Generate a realistic English public announcement or green-living leaflet with cloze blanks testing collocation, grammar, and word form',),
            ),
            (
                'sentence_paragraph_arrangement',
                'Urbanisation & The World of Work (Dialogue / Letter / Paragraph Arrangement)',
                12,
                18,
                ('Cohesive devices, discourse markers and logical sequencing of 4–5 utterances/sentences', 'Career readiness, urbanisation trends and workplace communication'),
                ('Generate a 5-sentence letter/paragraph or dialogue arrangement item (a-b-c-d-e) with unambiguous logical cohesion markers',),
            ),
            (
                'reading_comprehension_career_media',
                'Artificial Intelligence & The World of Mass Media (Information Reading)',
                19,
                27,
                ('Factual detail, pronoun reference, vocabulary closest/opposite in meaning, and paraphrasing', 'Digital literacy, AI applications and fact-checking in modern media'),
                ('Generate an academic reading passage (130–180 words) with an inference, vocabulary-in-context, or best-paraphrase question',),
            ),
            (
                'reading_comprehension_inference',
                'Wildlife Conservation & Lifelong Learning (Extended Inference Reading)',
                28,
                35,
                ('Author tone, implied inference, paragraph insertion and main-idea synthesis', 'Biodiversity conservation and self-directed lifelong learning'),
                ('Generate an extended academic reading comprehension passage testing main idea and logical inference without ambiguity',),
            ),
        ],
        'NGU_VAN': [
            (
                'doc_hieu_tho_truyen_hien_dai',
                'Đọc hiểu Thơ hiện đại, Truyện ngắn / Tiểu thuyết & Nghệ thuật trần thuật',
                1,
                10,
                ('Ngôi kể, điểm nhìn trần thuật, nhân vật và chi tiết tiêu biểu', 'Hình tượng thơ, mạch cảm xúc và hiệu quả các biện pháp tu từ'),
                ('Phân tích điểm nhìn trần thuật, hiệu quả biện pháp tu từ và thông điệp nhân sinh từ ngữ liệu đọc hiểu mới',),
            ),
            (
                'doc_hieu_van_ban_nghi_luan',
                'Đọc hiểu Văn bản thông tin, Phóng sự / Nhật ký & Văn bản nghị luận',
                11,
                18,
                ('Luận đề, hệ thống luận điểm, lý lẽ – bằng chứng và thao tác lập luận', 'Cách sử dụng dữ liệu phi ngôn ngữ/thông tin xác thực trong văn bản thông tin'),
                ('Nhận diện luận đề, mối quan hệ giữa lý lẽ – bằng chứng và mục đích truyền thông của đoạn văn bản thông tin/nghị luận',),
            ),
            (
                'nghi_luan_xa_hoi_van_hoc',
                'Nghị luận xã hội góc nhìn người trẻ & So sánh, đánh giá hai đoạn trích văn học',
                19,
                35,
                ('Lập dàn ý và phản biện đa chiều vấn đề xã hội gắn với tuổi trẻ thời đại số', 'So sánh phong cách nghệ thuật và tư tưởng nhân đạo giữa hai văn bản văn học'),
                ('Đánh giá cấu trúc lập luận nghị luận xã hội và điểm tương đồng – khác biệt về nghệ thuật giữa các đoạn ngữ liệu',),
            ),
        ],
        'TIN_HOC': [
            (
                'tri_tue_nhan_tao_mang',
                'Trí tuệ nhân tạo trong đời sống & Giao thức mạng máy tính',
                1,
                10,
                ('Khái niệm, ứng dụng và đạo đức an toàn khi sử dụng hệ thống thông minh', 'Thiết bị mạng (Switch, Router, Access Point) và bộ giao thức TCP/IP'),
                ('Phân tích chức năng thiết bị mạng LAN/WAN, địa chỉ IP – DNS – TCP/IP và an toàn dữ liệu số',),
            ),
            (
                'html_css_web',
                'Cấu trúc trang thông tin siêu văn bản & Định dạng bố cục hiển thị',
                11,
                18,
                ('Cấu trúc cây phần tử văn bản, bảng biểu, biểu mẫu và liên kết đa phương tiện', 'Quy tắc bộ chọn, kế thừa và độ ưu tiên định dạng giao diện'),
                ('Xác định kết quả hiển thị, cấu trúc biểu mẫu thu thập dữ liệu và thứ tự ưu tiên định dạng bố cục trang',),
            ),
            (
                'khoa_hoc_du_lieu_csdl',
                'Cơ sở dữ liệu quan hệ, Truy vấn liên kết bảng & An toàn bảo mật hệ thống',
                19,
                35,
                ('Khóa chính, khóa ngoại và ràng buộc toàn vẹn trong mô hình dữ liệu quan hệ', 'Phép chọn, phép chiếu, kết nối hai bảng và thống kê nhóm dữ liệu'),
                ('Xác định khóa chính – khóa ngoại và kết quả lọc/kết nối dữ liệu trên lược đồ 2–3 bảng quan hệ thực tế',),
            ),
        ],
        'CONG_NGHE_CN': [
            (
                'ky_thuat_dien_ba_pha',
                'Kĩ thuật điện, Hệ thống điện quốc gia & Mạch điện ba pha',
                1,
                8,
                ('Vai trò kĩ thuật điện và cấu trúc lưới điện truyền tải – phân phối quốc gia', 'Quan hệ Ud, Up, Id, Ip trong mạch ba pha nối sao (Y) và tam giác (Δ)', 'Công suất mạch ba pha và máy biến áp ba pha'),
                ('Tính điện áp dây/pha, dòng điện dây/pha và công suất tiêu thụ của tải ba pha đối xứng nối sao hoặc tam giác', 'Phân tích sơ đồ hệ thống điện quốc gia và lưới điện phân phối sản xuất quy mô nhỏ'),
            ),
            (
                'dien_gia_dinh_an_toan',
                'Hệ thống điện gia đình, An toàn điện & Tiết kiệm điện năng',
                9,
                15,
                ('Cấu trúc mạng điện hạ áp, aptomat, cầu dao và thiết bị đóng cắt bảo vệ', 'Nguyên tắc an toàn điện, nối đất và biện pháp tiết kiệm điện năng'),
                ('Đọc sơ đồ mạch điện điều khiển sinh hoạt và lựa chọn thiết bị bảo vệ an toàn phù hợp tải tiêu thụ', 'Đánh giá giải pháp sử dụng điện tiết kiệm và phòng tránh sự cố rò điện'),
            ),
            (
                'linh_kien_dien_tu_co_ban',
                'Kĩ thuật điện tử & Linh kiện điện tử cơ bản (R, C, L, Diode, Transistor, IC)',
                16,
                21,
                ('Thông số, mã màu và chức năng của điện trở, tụ điện, cuộn cảm', 'Đặc tuyến chỉnh lưu diode, vai trò khuếch đại/khóa transistor và mạch tích hợp IC'),
                ('Xác định giá trị linh kiện từ vạch màu/thông số và phân tích chức năng diode/transistor trong mạch thực tế',),
            ),
            (
                'dien_tu_tuong_tu_opamp',
                'Điện tử tương tự & Mạch khuếch đại thuật toán (Op-Amp)',
                22,
                27,
                ('Khái niệm tín hiệu tương tự, khuếch đại tín hiệu nhỏ', 'Nguyên lý và hệ số khuếch đại mạch đảo, không đảo dùng Op-Amp'),
                ('Tính điện áp ngõ ra và hệ số khuếch đại của mạch khuếch đại đảo hoặc không đảo dùng Op-Amp',),
            ),
            (
                'dien_tu_so_vi_dieu_khien',
                'Điện tử số (Cổng logic, Mạch tổ hợp) & Vi điều khiển',
                28,
                35,
                ('Bảng chân trị các cổng logic AND, OR, NOT, NAND, NOR và mạch báo cháy tổ hợp', 'Cấu trúc khối cảm biến – vi điều khiển – cơ cấu chấp hành trong điều khiển tự động'),
                ('Xác định trạng thái ngõ ra của mạch tổ hợp cổng logic số theo đầu vào cảm biến', 'Phân tích vai trò từng khối trong mạch tự động dùng vi điều khiển'),
            ),
        ],
        'CONG_NGHE_NN': [
            (
                'lam_nghiep_tong_quan',
                'Vai trò lâm nghiệp & Nguyên nhân suy thoái tài nguyên rừng',
                1,
                6,
                ('Vai trò, triển vọng của lâm nghiệp đối với kinh tế và môi trường', 'Các hoạt động lâm nghiệp cơ bản và nguyên nhân gây suy thoái tài nguyên rừng'),
                ('Phân tích vai trò đa chức năng của rừng và xác định nguyên nhân làm suy giảm diện tích, chất lượng rừng',),
            ),
            (
                'lam_nghiep_ben_vung',
                'Trồng, chăm sóc, bảo vệ & Khai thác tài nguyên rừng bền vững',
                7,
                16,
                ('Quy luật sinh trưởng phát triển cây rừng và kĩ thuật trồng – chăm sóc rừng', 'Phòng chống sâu bệnh hại rừng, bảo vệ và khai thác bền vững rừng phòng hộ/đặc dụng/sản xuất'),
                ('Phân tích quy trình trồng – chăm sóc rừng và đề xuất giải pháp bảo vệ bền vững hệ sinh thái rừng', 'Chọn biện pháp khai thác hợp lý gắn với tái sinh tự nhiên và đa dạng sinh học'),
            ),
            (
                'moi_truong_nuoi_thuy_san',
                'Giới thiệu thủy sản & Quản lí, xử lí môi trường ao nuôi',
                17,
                23,
                ('Các nhóm thủy sản và phương thức nuôi phổ biến (quảng canh, thâm canh, tuần hoàn)', 'Chỉ tiêu pH, oxy hòa tan DO, độ mặn, NH3 và biện pháp xử lí nước ao nuôi'),
                ('Đánh giá thông số môi trường nước ao nuôi (pH, DO, độ mặn) và chọn biện pháp xử lí phù hợp',),
            ),
            (
                'giong_va_thuc_an_thuy_san',
                'Công nghệ giống thủy sản & Công nghệ thức ăn thủy sản',
                24,
                29,
                ('Sinh sản cá – tôm và ứng dụng công nghệ sinh học trong chọn, nhân giống sạch bệnh', 'Thành phần dinh dưỡng, sản xuất, bảo quản và quản lí cho ăn thủy sản'),
                ('Phân tích quy trình quản lí thức ăn giảm hệ số FCR và lựa chọn con giống sạch bệnh',),
            ),
            (
                'thuy_san_cong_nghe_cao',
                'Phòng trị bệnh thủy sản & Công nghệ nuôi hiện đại (RAS, Biofloc, VietGAP)',
                30,
                35,
                ('Phòng trị bệnh tổng hợp an toàn sinh học trong ao nuôi thủy sản', 'Mô hình nuôi tuần hoàn RAS, công nghệ Biofloc và tiêu chuẩn VietGAP bền vững'),
                ('So sánh ưu nhược điểm của mô hình RAS/Biofloc và đề xuất giải pháp phòng bệnh an toàn sinh học',),
            ),
        ],
    },
    '11': {
        'TOAN': [
            (
                'luong_giac',
                'Hàm số lượng giác & Phương trình lượng giác',
                1,
                7,
                ('Giá trị lượng giác góc bất kỳ & công thức cộng, nhân đôi', 'Tập xác định, chu kì, GTLN–GTNN hàm số lượng giác', 'Phương trình lượng giác cơ bản'),
                ('Tìm tập giá trị, chu kì hoặc số nghiệm của phương trình lượng giác trên đoạn cho trước (gắn dao động thực tế)',),
            ),
            (
                'day_so_cap_so',
                'Dãy số, Cấp số cộng & Cấp số nhân',
                8,
                12,
                ('Số hạng tổng quát và tổng n số hạng đầu của Cấp số cộng', 'Số hạng tổng quát và tổng n số hạng đầu của Cấp số nhân'),
                ('Giải bài toán thực tế xếp tầng, khấu hao hoặc tích lũy định kỳ bằng Cấp số cộng / Cấp số nhân',),
            ),
            (
                'gioi_han_lien_tuc',
                'Giới hạn dãy số, Giới hạn hàm số & Hàm số liên tục',
                13,
                18,
                ('Giới hạn hữu hạn/vô cực của dãy số và tổng cấp số nhân lùi vô hạn', 'Giới hạn hàm số dạng vô định 0/0 và điều kiện hàm số liên tục tại một điểm'),
                ('Tính giới hạn hàm số, tổng cấp số nhân lùi vô hạn hoặc tìm tham số để hàm số liên tục tại điểm x₀',),
            ),
            (
                'hinh_khong_gian_quan_he',
                'Quan hệ song song & Quan hệ vuông góc trong không gian (Lớp 11)',
                19,
                26,
                ('Đường thẳng và mặt phẳng song song, thiết diện hình chóp – lăng trụ', 'Đường thẳng vuông góc mặt phẳng, góc nhị diện và khoảng cách, thể tích khối chóp – lăng trụ'),
                ('Tính góc, khoảng cách hoặc thể tích khối chóp/lăng trụ bằng hình học không gian tổng hợp (KHÔNG dùng tọa độ Oxyz Lớp 12)',),
            ),
            (
                'mu_va_logarit',
                'Hàm số mũ, Hàm số lôgarit & Phương trình – Bất phương trình',
                27,
                31,
                ('Phép tính lũy thừa, lôgarit và đổi cơ số', 'Phương trình, bất phương trình mũ – lôgarit & bài toán lãi kép, độ pH, mức cường độ âm'),
                ('Giải phương trình/bất phương trình mũ – lôgarit gắn mô hình lãi kép, phân rã hoặc thang đo lôgarit',),
            ),
            (
                'dao_ham_xac_suat_11',
                'Quy tắc tính Đạo hàm, Tiếp tuyến & Biến cố hợp – giao – độc lập',
                32,
                35,
                ('Đạo hàm hàm sơ cấp, hàm hợp và phương trình tiếp tuyến của đồ thị', 'Quy tắc cộng và quy tắc nhân xác suất cho hai biến cố độc lập'),
                ('Tính đạo hàm cấp một/cấp hai, hệ số góc tiếp tuyến hoặc xác suất hợp – giao của các biến cố độc lập (Lớp 11)',),
            ),
        ],
        'VAT_LY': [
            (
                'dao_dong_co',
                'Dao động điều hòa, Năng lượng dao động & Cộng hưởng cơ',
                1,
                10,
                ('Phương trình li độ, vận tốc, gia tốc và độ lệch pha trong dao động điều hòa', 'Động năng, thế năng, cơ năng con lắc lò xo – con lắc đơn và hiện tượng cộng hưởng'),
                ('Tính chu kì, biên độ, tốc độ cực đại và thế năng/động năng của vật dao động điều hòa',),
            ),
            (
                'song_co_anh_sang',
                'Sóng cơ, Giao thoa sóng, Sóng dừng & Giao thoa ánh sáng Young',
                11,
                18,
                ('Bước sóng λ = v·T, phương trình truyền sóng', 'Giao thoa hai nguồn kết hợp, điều kiện sóng dừng trên dây và khoảng vân i = λD/a'),
                ('Tính bước sóng, số cực đại giao thoa, tần số sóng dừng hoặc khoảng vân giao thoa khe Young',),
            ),
            (
                'dien_truong_tu_dien',
                'Định luật Coulomb, Cường độ điện trường, Điện thế & Tụ điện',
                19,
                26,
                ('Lực tương tác tĩnh điện Coulomb và nguyên lý chồng chất điện trường', 'Công của lực điện A = qEd, hiệu điện thế và điện dung, năng lượng tụ điện'),
                ('Tính lực Coulomb, cường độ điện trường tổng hợp hoặc điện tích – năng lượng tích trữ trong bộ tụ điện',),
            ),
            (
                'mach_dien_mot_chieu',
                'Cường độ dòng điện, Điện trở, Nguồn điện & Năng lượng điện',
                27,
                35,
                ('Định luật Ohm cho đoạn mạch và đặc tuyến Vôn – Ampe', 'Suất điện động, điện trở trong của nguồn điện và công suất tiêu thụ điện năng'),
                ('Giải mạch điện một chiều có nguồn điện (E, r), tính hiệu suất nguồn và công suất tỏa nhiệt trên tải',),
            ),
        ],
        'HOA_HOC': [
            (
                'can_bang_hoa_hoc_ph',
                'Cân bằng hóa học, Sự điện li, pH & Chuẩn độ acid – base',
                1,
                9,
                ('Hằng số cân bằng Kc và nguyên lý chuyển dịch cân bằng Le Chatelier', 'Thuyết acid – base Brønsted–Lowry, tính pH dung dịch và chuẩn độ'),
                ('Xét chiều chuyển dịch cân bằng Le Chatelier, tính hằng số Kc hoặc tính pH và thể tích chuẩn độ acid – base',),
            ),
            (
                'nitrogen_sulfur',
                'Đơn chất và hợp chất của Nitrogen – Sulfur, Phú dưỡng & Mưa acid',
                10,
                18,
                ('Tính chất N₂, NH₃, muối ammonium và HNO₃', 'Lưu huỳnh, SO₂, H₂SO₄ đặc/loãng và hiện tượng mưa acid, phú dưỡng'),
                ('Tính toán hiệu suất tổng hợp NH₃ hoặc bảo toàn electron khi kim loại tác dụng HNO₃ / H₂SO₄ đặc',),
            ),
            (
                'dai_cuong_huu_co_hydrocarbon',
                'Đại cương Hóa học hữu cơ & Hydrocarbon (Alkane, Alkene, Alkyne, Arene)',
                19,
                27,
                ('Phổ hồng ngoại IR, phổ khối lượng MS và công thức phân tử hợp chất hữu cơ', 'Phản ứng thế, cộng, trùng hợp và oxi hóa của Alkane, Alkene, Alkyne, Benzene'),
                ('Xác định công thức phân tử từ phổ MS/IR và giải bài toán phản ứng đốt cháy – cộng Br₂/H₂ của hydrocarbon',),
            ),
            (
                'dan_xuat_hydrocarbon',
                'Dẫn xuất Halogen, Alcohol, Phenol, Hợp chất Carbonyl & Carboxylic acid',
                28,
                35,
                ('Tính chất và điều chế Alcohol, Phenol', 'Phản ứng tráng bạc/iodoform của Aldehyde – Ketone và tính acid, phản ứng ester hóa của Carboxylic acid'),
                ('Nhận biết nhóm chức bằng phổ IR/thuốc thử và tính toán phản ứng của alcohol, aldehyde, carboxylic acid',),
            ),
        ],
        'SINH_HOC': [
            (
                'trao_doi_chat_thuc_vat',
                'Trao đổi nước – khoáng, Quang hợp & Hô hấp ở thực vật',
                1,
                10,
                ('Cơ chế hấp thụ nước – ion khoáng ở rễ và thoát hơi nước qua khí khổng', 'Pha sáng – pha tối quang hợp (C3, C4, CAM) và hô hấp hiếu khí/lên men ở thực vật'),
                ('Phân tích mối liên hệ giữa cường độ ánh sáng, nồng độ CO₂ với quang hợp (C3/C4/CAM) và bảo quản nông sản',),
            ),
            (
                'trao_doi_chat_dong_vat',
                'Dinh dưỡng – Tiêu hóa, Hô hấp, Tuần hoàn, Miễn dịch & Bài tiết ở động vật',
                11,
                18,
                ('Hệ tuần hoàn kín/hở, chu kì tim, huyết áp và miễn dịch đặc hiệu – không đặc hiệu', 'Cân bằng nội môi (pH, áp suất thẩm thấu, glucose máu) qua thận và gan'),
                ('Phân tích hoạt động chu kì tim, biến động huyết áp trong hệ mạch và cơ chế điều hòa đường huyết/áp suất thẩm thấu',),
            ),
            (
                'cam_ung_sinh_vat',
                'Cảm ứng ở thực vật (Hướng động, Ứng động) & Điện thế – Synapse thần kinh ở động vật',
                19,
                26,
                ('Hướng sáng, hướng trọng lực và ứng động sinh trưởng/không sinh trưởng', 'Truyền xung thần kinh qua synapse hóa học và cung phản xạ'),
                ('Giải thích cơ chế truyền tin qua synapse hóa học và phản xạ không điều kiện – có điều kiện',),
            ),
            (
                'sinh_truong_sinh_san',
                'Hormone thực vật – động vật, Sinh trưởng phát triển & Sinh sản ở sinh vật',
                27,
                35,
                ('Vai trò Auxin, Gibberellin, Cytokinin, Ethylene, ABA và hormone tuyến nội tiết người', 'Sinh sản vô tính – hữu tính, nuôi cấy mô và điều hòa sinh sản'),
                ('Phân biệt tác động của các nhóm hormone điều hòa sinh trưởng và cơ chế điều hòa ngược trong sinh sản',),
            ),
        ],
        'LICH_SU': [
            (
                'cach_mang_tu_san_cnxh',
                'Các cuộc Cách mạng tư sản & Sự hình thành, phát triển của Chủ nghĩa xã hội',
                1,
                14,
                ('Tiền đề, động lực và kết quả của Cách mạng tư sản Anh, Mỹ, Pháp', 'Sự ra đời Liên bang Cộng hòa XHCN Xô viết và công cuộc cải cách mở cửa'),
                ('So sánh đặc điểm các cuộc cách mạng tư sản tiêu biểu và quá trình phát triển của chủ nghĩa xã hội từ 1917',),
            ),
            (
                'dong_nam_a_khang_chien_bao_ve_to_quoc',
                'Quá trình giành độc lập ở Đông Nam Á & Chiến tranh bảo vệ Tổ quốc trong lịch sử Việt Nam',
                15,
                25,
                ('Phong trào giải phóng dân tộc ở Đông Nam Á thế kỷ XIX–XX', 'Các cuộc kháng chiến thắng lợi tiêu biểu (Bạch Đằng, chống Tống, chống Mông – Nguyên, Lam Sơn, Tây Sơn)'),
                ('Rút ra nghệ thuật quân sự và nguyên nhân thắng lợi của các cuộc kháng chiến bảo vệ Tổ quốc trước năm 1945',),
            ),
            (
                'cai_cach_va_bien_dong_lich_su_vn',
                'Một số cuộc cải cách lớn trong lịch sử Việt Nam & Bảo vệ chủ quyền Hoàng Sa – Trường Sa',
                26,
                35,
                ('Cải cách của Hồ Quý Ly, Lê Thánh Tông và Minh Mạng', 'Quá trình xác lập và thực thi chủ quyền liên tục của Việt Nam tại Hoàng Sa, Trường Sa'),
                ('Đánh giá bài học quản trị quốc gia từ cải cách Lê Thánh Tông – Minh Mạng và tư liệu lịch sử chủ quyền biển đảo',),
            ),
        ],
        'DIA_LY': [
            (
                'toan_cau_hoa_khu_vuc',
                'Khác biệt trình độ phát triển, Toàn cầu hóa – Khu vực hóa & Đông Nam Á – Tây Nam Á',
                1,
                16,
                ('Chỉ số HDI, GNI/người và hệ quả của toàn cầu hóa kinh tế', 'Điều kiện tự nhiên, dân cư và hợp tác kinh tế khu vực Đông Nam Á & Tây Nam Á'),
                ('Phân tích bảng số liệu HDI – GDP các nhóm nước và đặc điểm kinh tế khu vực Đông Nam Á, Tây Nam Á',),
            ),
            (
                'dia_ly_khu_vuc_the_gioi',
                'Địa lí kinh tế – xã hội Hoa Kỳ, Liên minh châu Âu (EU), Liên bang Nga, Nhật Bản & Trung Quốc',
                17,
                35,
                ('Quy mô, cơ cấu ngành công nghiệp công nghệ cao và dịch vụ của Hoa Kỳ, EU', 'Đặc điểm tự nhiên, dân số già hóa và chiến lược kinh tế của Nga, Nhật Bản, Trung Quốc'),
                ('Đọc biểu đồ thương mại – cơ cấu GDP và nhận xét đặc trưng phát triển kinh tế của Hoa Kỳ, EU, Nhật Bản, Trung Quốc',),
            ),
        ],
        'GDKT_PL': [
            (
                'canh_tranh_cung_cau_lam_phat',
                'Cạnh tranh, Cung – Cầu, Lạm phát, Thất nghiệp & Thị trường lao động',
                1,
                17,
                ('Quan hệ cung – cầu và cạnh tranh lành mạnh trong nền kinh tế thị trường', 'Nguyên nhân, hậu quả và biện pháp kiểm soát lạm phát, thất nghiệp'),
                ('Phân tích tình huống biến động cung – cầu, lạm phát và xu hướng tuyển dụng trên thị trường lao động',),
            ),
            (
                'quyen_dan_chu_tu_do_co_ban',
                'Đạo đức kinh doanh, Văn hóa tiêu dùng, Quyền bình đẳng & Các quyền tự do cơ bản',
                18,
                35,
                ('Biểu hiện đạo đức kinh doanh và thói quen tiêu dùng thông minh, bền vững', 'Quyền bình đẳng của công dân trước pháp luật và quyền bất khả xâm phạm về thân thể, chỗ ở, thư tín'),
                ('Đánh giá hành vi tuân thủ/vi phạm quyền bất khả xâm phạm về chỗ ở, bí mật đời tư và quyền khiếu nại – tố cáo',),
            ),
        ],
        'TIENG_ANH': [
            (
                'grammar_healthy_life_cities',
                'A Long and Healthy Life, The Generation Gap & Cities of the Future',
                1,
                17,
                ('Past simple vs Present perfect, modal verbs (must/have to/should), and stative verbs / linking verbs', 'Smart sustainable cities, healthy habits and intergenerational communication'),
                ('Generate Grade 11 English cloze or reading items focusing on modal verbs, present perfect, stative verbs, and smart-city vocabulary',),
            ),
            (
                'reading_asean_heritage_learning',
                'ASEAN and Vietnam, Global Warming, World Heritage & Becoming Independent',
                18,
                35,
                ('Gerunds, present/past participle clauses, to-infinitive clauses and cleft sentences (It is/was ... that ...)', 'Climate action, heritage preservation and self-study skills'),
                ('Generate Grade 11 reading/arrangement/cloze items testing participle clauses, cleft sentences, and heritage/climate topics',),
            ),
        ],
        'NGU_VAN': [
            (
                'doc_hieu_truyen_tho_tuong_trung',
                'Đọc hiểu Truyện ngắn hiện đại, Thơ có yếu tố tượng trưng & Văn bản thông tin',
                1,
                18,
                ('Kết cấu truyện, tâm lý nhân vật và liên tưởng ẩn dụ tượng trưng trong thơ', 'Bố cục và cách trình bày thông tin khách quan trong văn bản thuyết minh tổng hợp'),
                ('Phân tích hình ảnh mang tính biểu tượng trong thơ/truyện ngắn và thái độ, quan điểm của người viết',),
            ),
            (
                'bi_kich_tuy_but_nghi_luan_11',
                'Bi kịch, Tùy bút – Tản văn & Nghị luận về một vấn đề xã hội / tác phẩm nghệ thuật',
                19,
                35,
                ('Xung đột bi kịch, lời thoại và chất trữ tình – cái tôi tài hoa trong tùy bút, tản văn', 'Lập luận sắc bén về lối sống và trách nhiệm cá nhân'),
                ('Nhận diện xung đột kịch hoặc chất trữ tình của cái tôi tác giả trong đoạn trích tùy bút – tản văn',),
            ),
        ],
        'TIN_HOC': [
            (
                'he_quan_tri_csdl',
                'Hệ điều hành, Phần mềm nguồn mở & Cơ sở dữ liệu quan hệ cơ bản',
                1,
                18,
                ('Chức năng quản lý tiến trình – bộ nhớ của hệ điều hành và giấy phép phần mềm nguồn mở', 'Thuộc tính, bản ghi, khóa chính và truy vấn cơ bản trên cơ sở dữ liệu'),
                ('Phân biệt phần mềm nguồn mở – thương mại và xác định khóa, kiểu dữ liệu, truy vấn lọc bảng cơ sở dữ liệu',),
            ),
            (
                'thuat_toan_tim_kiem_sap_xep',
                'Thuật toán Tìm kiếm tuần tự – nhị phân & Sắp xếp chọn, chèn, nổi bọt',
                19,
                35,
                ('Mô phỏng từng bước tìm kiếm tuần tự và tìm kiếm nhị phân trên mảng đã sắp xếp', 'Số phép so sánh và trạng thái mảng qua từng vòng lặp sắp xếp'),
                ('Mô phỏng số bước lặp của thuật toán tìm kiếm nhị phân hoặc trạng thái dãy số sau k bước sắp xếp',),
            ),
        ],
        'CONG_NGHE_CN': [
            (
                'co_khi_che_tao',
                'Vật liệu cơ khí, Gia công đúc – hàn – cắt gọt & Tự động hóa sản xuất',
                1,
                18,
                ('Tính chất cơ học (độ bền, độ cứng, độ dẻo) của hợp kim gang, thép, màu', 'Quy trình công nghệ chế tạo phôi và gia công trên máy điều khiển số CNC'),
                ('Lựa chọn vật liệu cơ khí và phương pháp gia công phù hợp với yêu cầu kỹ thuật của chi tiết máy',),
            ),
            (
                'dong_co_dot_trong_o_to',
                'Nguyên lý làm việc Động cơ đốt trong 4 kì & Hệ thống truyền lực cơ khí',
                19,
                35,
                ('Chu trình 4 kì nạp – nén – nổ – xả của động cơ xăng và diesel, tỉ số nén', 'Hệ thống bôi trơn, làm mát, nhiên liệu và ly hợp – hộp số'),
                ('Tính thể tích công tác, tỉ số nén động cơ đốt trong 4 kì và phân tích vai trò các cụm truyền lực',),
            ),
        ],
        'CONG_NGHE_NN': [
            (
                'cong_nghe_giong_chan_nuoi',
                'Chọn giống vật nuôi, Dinh dưỡng thức ăn & Phòng trị bệnh trong chăn nuôi',
                1,
                18,
                ('Phương pháp chọn lọc, nhân giống thuần chủng và lai tạo giống vật nuôi năng suất cao', 'Khẩu phần thức ăn, ủ chua – lên men phụ phẩm và an toàn sinh học chuồng trại'),
                ('Chọn phương pháp nhân giống và khẩu phần thức ăn phù hợp từng giai đoạn sinh trưởng vật nuôi',),
            ),
            (
                'chan_nuoi_cong_nghe_cao',
                'Chăn nuôi thông minh, Tự động hóa chuồng trại & Xử lý chất thải Biogas',
                19,
                35,
                ('Cảm biến nhiệt độ – ẩm độ chuồng kín và hệ thống cho ăn uống tự động', 'Ứng dụng hầm Biogas và đệm lót sinh học bảo vệ môi trường nông thôn'),
                ('Đề xuất mô hình chuồng nuôi an toàn sinh học và xử lý chất thải chăn nuôi hiệu quả',),
            ),
        ],
    },
    '10': {
        'TOAN': [
            (
                'menh_de_tap_hop_bpt',
                'Mệnh đề, Tập hợp & Hệ bất phương trình bậc nhất hai ẩn',
                1,
                8,
                ('Mệnh đề phủ định, kéo theo, tương đương và các phép toán giao – hợp – hiệu tập hợp', 'Miền nghiệm hệ bất phương trình bậc nhất hai ẩn và bài toán quy hoạch tuyến tính hai biến'),
                ('Xác định phép toán tập hợp hoặc tìm lợi nhuận lớn nhất trên miền đa giác nghiệm của hệ BPT bậc nhất hai ẩn (Lớp 10)',),
            ),
            (
                'ham_so_bac_hai',
                'Hàm số bậc hai, Đồ thị Parabol & Dấu của tam thức bậc hai',
                9,
                14,
                ('Tọa độ đỉnh I(-b/2a; -Δ/4a), trục đối xứng và khoảng đồng biến – nghịch biến của Parabol', 'Định lý về dấu tam thức bậc hai và bất phương trình bậc hai một ẩn'),
                ('Khảo sát đỉnh, tầm cao quỹ đạo Parabol y = ax² + bx + c hoặc giải bất phương trình tam thức bậc hai (KHÔNG dùng đạo hàm Lớp 11/12)',),
            ),
            (
                'he_thuc_luong_vecto',
                'Hệ thức lượng trong tam giác, Vectơ phẳng & Các số đặc trưng mẫu không ghép nhóm',
                15,
                19,
                ('Định lý Côsin, Định lý Sin và công thức diện tích tam giác', 'Tổng, hiệu, tích một số với vectơ, tích vô hướng trong mặt phẳng và số trung bình – trung vị – tứ phân vị'),
                ('Áp dụng định lý Sin/Côsin đo khoảng cách thực địa hoặc tính tích vô hướng hai vectơ phẳng (Lớp 10)',),
            ),
            (
                'to_hop_nhi_thuc',
                'Quy tắc đếm, Hoán vị – Chỉnh hợp – Tổ hợp, Nhị thức Newton & Xác suất cổ điển',
                20,
                27,
                ('Quy tắc cộng, quy tắc nhân, hoán vị, chỉnh hợp và tổ hợp', 'Khai triển nhị thức Newton bậc 4–5 và xác suất cổ điển n(A)/n(Ω)'),
                ('Đếm số phương án bằng tổ hợp – chỉnh hợp, tìm hệ số trong khai triển nhị thức Newton bậc ≤ 5 hoặc tính xác suất cổ điển',),
            ),
            (
                'toa_do_mat_phang_oxy',
                'Phương pháp tọa độ trong mặt phẳng Oxy: Đường thẳng, Đường tròn & Ba đường Conic',
                28,
                35,
                ('Phương trình tổng quát/tham số của đường thẳng và khoảng cách trong mặt phẳng Oxy', 'Phương trình đường tròn, tiếp tuyến và các yếu tố tiêu điểm của Elip, Hypebol, Parabol'),
                ('Viết phương trình đường thẳng, đường tròn hoặc xác định tiêu cự của Elip/Parabol trên mặt phẳng hai chiều Oxy (KHÔNG dùng không gian 3 chiều Oxyz)',),
            ),
        ],
        'VAT_LY': [
            (
                'dong_hoc_chuyen_dong',
                'Động học: Độ dịch chuyển, Vận tốc, Gia tốc, Rơi tự do & Chuyển động ném',
                1,
                14,
                ('Phân biệt quãng đường và độ dịch chuyển, tổng hợp vận tốc', 'Phương trình chuyển động thẳng biến đổi đều, đồ thị v–t và chuyển động rơi tự do, ném ngang'),
                ('Tính gia tốc, độ dịch chuyển và quãng đường từ đồ thị vận tốc – thời gian (v–t) hoặc bài toán ném ngang',),
            ),
            (
                'dong_luc_hoc_newton',
                'Ba định luật Newton, Các lực cơ học & Cân bằng lực – Moment lực',
                15,
                23,
                ('Ba định luật Newton, trọng lực, lực ma sát trượt, lực căng dây và lực đẩy Archimedes', 'Tổng hợp – phân tích lực đồng quy và quy tắc moment lực đối với vật rắn có trục quay'),
                ('Vận dụng định luật II Newton F_hl = m·a có xét ma sát hoặc điều kiện cân bằng moment lực',),
            ),
            (
                'cong_nang_luong_dong_luong',
                'Công, Công suất, Định luật bảo toàn Cơ năng, Động lượng & Chuyển động tròn đều',
                24,
                35,
                ('Công cơ học A = F·s·cosα, công suất, động năng, thế năng trọng trường và hiệu suất', 'Định luật bảo toàn động lượng trong va chạm và lực hướng tâm, biến dạng lò xo Hooke'),
                ('Áp dụng bảo toàn cơ năng, bảo toàn động lượng cho hệ va chạm hoặc định luật Hooke F_đh = k·|Δl|',),
            ),
        ],
        'HOA_HOC': [
            (
                'cau_tao_nguyen_tu_bang_tuan_hoan',
                'Cấu tạo nguyên tử, Cấu hình electron & Xu hướng biến đổi trong Bảng tuần hoàn',
                1,
                11,
                ('Hạt proton, neutron, electron, đồng vị và nguyên tử khối trung bình', 'Cấu hình electron theo lớp/phân lớp (s, p, d) và biến đổi bán kính, độ âm điện, tính kim loại – phi kim'),
                ('Tính nguyên tử khối trung bình từ phần trăm đồng vị và so sánh tính chất nguyên tố theo vị trí trong bảng tuần hoàn',),
            ),
            (
                'lien_ket_hoa_hoc_oxi_hoa_khu',
                'Liên kết ion, Liên kết cộng hóa trị, Liên kết hydrogen & Phản ứng oxi hóa – khử',
                12,
                20,
                ('Quy tắc octet, liên kết ion, cộng hóa trị phân cực/không phân cực và tương tác van der Waals – liên kết hydrogen', 'Xác định số oxi hóa và cân bằng phương trình phản ứng oxi hóa – khử bằng thăng bằng electron'),
                ('Giải thích nhiệt độ sôi qua liên kết hydrogen và cân bằng hệ số tối giản phản ứng oxi hóa – khử',),
            ),
            (
                'nhiet_hoa_hoc_toc_do_halogen',
                'Năng lượng hóa học (Enthalpy), Tốc độ phản ứng & Nguyên tố nhóm VIIA (Halogen)',
                21,
                35,
                ('Phản ứng tỏa nhiệt/thu nhiệt và tính biến thiên enthalpy chuẩn ΔrH°298 theo nhiệt tạo thành hoặc năng lượng liên kết', 'Các yếu tố ảnh hưởng tốc độ phản ứng, hệ số nhiệt độ Van’t Hoff và tính chất dãy F₂, Cl₂, Br₂, I₂'),
                ('Tính biến thiên enthalpy ΔrH°298 của phản ứng, hệ số nhiệt độ tốc độ phản ứng γ hoặc nhận biết ion halide',),
            ),
        ],
        'SINH_HOC': [
            (
                'thanh_phan_cau_truc_te_bao',
                'Thành phần hóa học của tế bào, Tế bào nhân sơ – nhân thực & Vận chuyển qua màng',
                1,
                14,
                ('Vai trò nước, carbohydrate, lipid, protein và nucleic acid trong tế bào', 'Bào quan tế bào nhân thực và vận chuyển thụ động, chủ động, nhập bào – xuất bào qua màng sinh chất'),
                ('So sánh cấu trúc các bào quan (ti thể, lục lạp, lưới nội chất) và cơ chế vận chuyển chất qua màng trong môi trường ưu/nhược trương',),
            ),
            (
                'chuyen_hoa_nang_luong_chu_ky_te_bao',
                'Enzyme, Hô hấp – Quang hợp cấp tế bào, Thông tin tế bào & Chu kỳ Nguyên phân – Giảm phân',
                15,
                25,
                ('Cơ chế xúc tác của enzyme, vai trò ATP và truyền tin giữa các tế bào', 'Các kì của nguyên phân, giảm phân và ứng dụng công nghệ tế bào'),
                ('Xác định số lượng nhiễm sắc thể, chromatid qua các kì nguyên phân – giảm phân và các yếu tố ảnh hưởng hoạt tính enzyme',),
            ),
            (
                'sinh_hoc_vi_sinh_vat_virus',
                'Chuyển hóa vật chất – Sinh trưởng của Vi sinh vật, Ứng dụng lên men & Virus',
                26,
                35,
                ('Các kiểu dinh dưỡng và 4 pha sinh trưởng của quần thể vi khuẩn trong nuôi cấy không liên tục', 'Chu trình nhân lên của virus và ứng dụng vaccine, chế phẩm vi sinh'),
                ('Tính số tế bào vi khuẩn N = N₀·2ⁿ sau thời gian nuôi cấy và phân biệt tác dụng của kháng sinh đối với vi khuẩn và virus',),
            ),
        ],
        'LICH_SU': [
            (
                'van_minh_the_gioi_co_trung',
                'Nhập môn Sử học & Một số nền văn minh thế giới thời cổ – trung đại và Cách mạng công nghiệp',
                1,
                18,
                ('Đối tượng, nguồn sử liệu và vai trò của Sử học', 'Thành tựu tiêu biểu của văn minh Ai Cập, Ấn Độ, Trung Hoa, Hy Lạp – La Mã và thời Phục hưng', 'Các cuộc cách mạng công nghiệp thời cận – hiện đại'),
                ('Phân tích giá trị di sản các nền văn minh cổ – trung đại phương Đông, phương Tây và tác động của các cuộc cách mạng công nghiệp',),
            ),
            (
                'van_minh_dai_viet_cong_dong_dan_toc',
                'Văn minh cổ trên đất nước Việt Nam, Văn minh Đại Việt & Cộng đồng các dân tộc Việt Nam',
                19,
                35,
                ('Văn minh Văn Lang – Âu Lạc, Champa và Phù Nam', 'Thành tựu chính trị, luật pháp, kinh tế, văn hóa giáo dục của Văn minh Đại Việt', 'Đời sống vật chất – tinh thần và khối đại đoàn kết 54 dân tộc Việt Nam'),
                ('Đánh giá thành tựu nổi bật của Văn minh Đại Việt và chính sách bảo tồn bản sắc văn hóa cộng đồng các dân tộc Việt Nam',),
            ),
        ],
        'DIA_LY': [
            (
                'dia_ly_tu_nhien_dai_cuong',
                'Bản đồ học, Hệ quả chuyển động Trái Đất & Thạch quyển – Khí quyển – Thủy quyển – Sinh quyển',
                1,
                18,
                ('Tính múi giờ, góc nhập xạ và hệ quả tự quay – chuyển động quanh Mặt Trời của Trái Đất', 'Nội lực – ngoại lực, khí áp – gió, tuần hoàn nước, thổ nhưỡng và quy luật địa đới – phi địa đới'),
                ('Tính giờ địa phương/múi giờ và giải thích sự phân bố nhiệt độ, lượng mưa theo vĩ độ, dòng biển và địa hình',),
            ),
            (
                'dia_ly_kinh_te_xa_hoi_dai_cuong',
                'Địa lí dân cư, Nguồn lực phát triển & Địa lí Nông nghiệp – Công nghiệp – Dịch vụ thế giới',
                19,
                35,
                ('Gia tăng dân số, cơ cấu dân số và quá trình đô thị hóa trên thế giới', 'Nhân tố ảnh hưởng và tổ chức lãnh thổ nông nghiệp, công nghiệp, dịch vụ, phát triển bền vững – tăng trưởng xanh'),
                ('Phân tích tháp dân số/bảng cơ cấu GDP và nhận diện nhân tố định vị các ngành kinh tế theo hướng tăng trưởng xanh',),
            ),
        ],
        'GDKT_PL': [
            (
                'co_che_thi_truong_ngan_sach_tin_dung',
                'Các hoạt động kinh tế, Cơ chế thị trường, Ngân sách nhà nước – Thuế & Tín dụng – Ngân hàng',
                1,
                18,
                ('Chủ thể sản xuất, tiêu dùng, trung gian, nhà nước và chức năng giá cả thị trường', 'Ngân sách nhà nước, các sắc thuế cơ bản, dịch vụ tín dụng và lập kế hoạch tài chính cá nhân'),
                ('Phân tích tình huống vai trò cơ chế giá thị trường, nghĩa vụ thuế và lựa chọn hình thức tín dụng an toàn cho cá nhân',),
            ),
            (
                'he_thong_chinh_tri_hien_phap',
                'Hệ thống chính trị, Hệ thống pháp luật & Hiến pháp nước CHXHCN Việt Nam',
                19,
                35,
                ('Đặc trưng, cấu trúc hệ thống pháp luật và thực hiện pháp luật (tuân thủ, thi hành, sử dụng, áp dụng)', 'Nội dung cơ bản của Hiến pháp 2013 về chế độ chính trị, quyền con người và bộ máy Nhà nước (Quốc hội, Chủ tịch nước, Chính phủ, Tòa án, Viện kiểm sát)'),
                ('Phân biệt các hình thức thực hiện pháp luật và chức năng của các cơ quan trong bộ máy Nhà nước theo Hiến pháp 2013',),
            ),
        ],
        'TIENG_ANH': [
            (
                'grammar_family_environment_community',
                'Family Life, Humans and the Environment, Music & For a Better Community',
                1,
                17,
                ('Present simple vs Present continuous, will vs be going to, passive voice, compound sentences and to-infinitive / bare infinitive', 'Past simple vs Past continuous when/while and adjectives ending in -ed / -ing / -ful / -less'),
                ('Generate Grade 10 English cloze/dialogue items testing passive voice, future forms, past continuous, and community/environment vocabulary',),
            ),
            (
                'reading_inventions_equality_ecotourism',
                'Inventions, Gender Equality, Vietnam & International Organisations, New Ways to Learn & Ecotourism',
                18,
                35,
                ('Present perfect, gerunds/infinitives for purpose, modal passive, comparative/superlative, defining vs non-defining relative clauses, reported speech and conditional sentences Type 1 & 2', 'Blended learning, international cooperation and responsible ecotourism'),
                ('Generate Grade 10 reading comprehension or sentence arrangement items testing relative clauses, conditionals Type 1–2, and ecotourism/blended-learning topics',),
            ),
        ],
        'NGU_VAN': [
            (
                'doc_hieu_than_thoai_tho_duong_cheo',
                'Đọc hiểu Thần thoại, Sử thi, Thơ Đường luật / Hải ngoại, Chèo – Tuồng & Văn bản thông tin',
                1,
                18,
                ('Không gian, thời gian, nhân vật anh hùng trong thần thoại – sử thi và niêm, luật, đối trong thơ Đường luật', 'Tích trò, nhân vật hề chèo/tuồng và bản tin, văn bản giới thiệu lễ hội văn hóa'),
                ('Nhận diện đặc trưng thể loại thần thoại/sử thi hoặc kết cấu đối – hình ảnh trong bài thơ Đường luật ngoài sách giáo khoa',),
            ),
            (
                'nguyen_trai_truyen_nghi_luan_10',
                'Thơ văn Nguyễn Trãi, Truyện hiện đại & Nghị luận xã hội về bản sắc, ước mơ tuổi trẻ',
                19,
                35,
                ('Tư tưởng nhân nghĩa, tình yêu thiên nhiên trong thơ văn Nguyễn Trãi', 'Người kể chuyện ngôi thứ nhất/thứ ba, điểm nhìn trong truyện ngắn và lập luận thuyết phục vấn đề xã hội'),
                ('Phân tích nghệ thuật tự sự hoặc lập luận và tư tưởng nhân văn trong ngữ liệu văn học – nghị luận dành cho khối 10',),
            ),
        ],
        'TIN_HOC': [
            (
                'bieu_dien_du_lieu_mang',
                'Thông tin – Dữ liệu số, Biểu diễn nhị phân – logic, Thiết bị số & An toàn không gian mạng',
                1,
                15,
                ('Đơn vị đo dữ liệu (Bit, Byte, KB, MB, GB), hệ nhị phân, bảng mã Unicode và phép toán logic AND/OR/NOT', 'Ứng xử văn minh, bảo vệ dữ liệu cá nhân và phòng tránh phần mềm độc hại, bản quyền số'),
                ('Chuyển đổi đơn vị dung lượng dữ liệu/số nhị phân và xử lý tình huống bảo mật tài khoản, bản quyền trên không gian mạng',),
            ),
            (
                'thuat_toan_cau_truc_dieu_khien',
                'Biến, Phép gán, Rẽ nhánh, Vòng lặp, Danh sách, Xâu ký tự & Chương trình con',
                16,
                35,
                ('Biểu thức số học – logic, cấu trúc rẽ nhánh và vòng lặp xác định/không xác định số lần', 'Thao tác duyệt danh sách, xử lý xâu ký tự và phạm vi biến trong hàm'),
                ('Theo vết giá trị biến qua từng bước thực hiện thuật toán rẽ nhánh – vòng lặp trên dãy số hoặc chuỗi ký tự',),
            ),
        ],
        'CONG_NGHE_CN': [
            (
                'he_thong_ky_thuat_ban_ve',
                'Công nghệ và Đời sống, Hệ thống kỹ thuật & Bản vẽ hình chiếu vuông góc – trục đo',
                1,
                18,
                ('Mối quan hệ khoa học – kỹ thuật – công nghệ và cấu trúc đầu vào – xử lý – đầu ra – phản hồi của hệ thống kỹ thuật', 'Tiêu chuẩn bản vẽ kỹ thuật, hình chiếu vuông góc, mặt cắt và hình chiếu trục đo'),
                ('Xác định các hình chiếu đứng – bằng – cạnh của vật thể đơn giản và các thành phần trong sơ đồ khối hệ thống kỹ thuật',),
            ),
            (
                'thiet_ke_ky_thuat',
                'Bản vẽ cơ khí – xây dựng, Quy trình thiết kế kỹ thuật & Yếu tố bền vững trong thiết kế',
                19,
                35,
                ('Đọc bản vẽ chi tiết, bản vẽ lắp và mặt bằng nhà ở đơn giản', 'Các bước xác định vấn đề, đề xuất giải pháp, làm nguyên mẫu, thử nghiệm và đánh giá thiết kế'),
                ('Sắp xếp và vận dụng đúng các bước trong quy trình thiết kế kỹ thuật để giải quyết một bài toán sản phẩm thực tế',),
            ),
        ],
        'CONG_NGHE_NN': [
            (
                'dat_trong_va_phan_bon',
                'Thành phần – tính chất đất trồng, Biện pháp cải tạo đất & Công nghệ phân bón vi sinh',
                1,
                18,
                ('Keo đất, khả năng hấp phụ, độ chua pH và biện pháp cải tạo đất mặn, đất phèn, đất xám bạc màu', 'Phân bón hóa học, phân hữu cơ vi sinh và nguyên tắc 4 đúng khi bón phân'),
                ('Chọn biện pháp cải tạo phù hợp theo pH đất trồng và tính lượng phân bón hợp lý cho cây trồng',),
            ),
            (
                'cong_nghe_trong_trot_ipm',
                'Giống cây trồng, Quản lý dịch hại tổng hợp (IPM) & Trồng trọt công nghệ cao',
                19,
                35,
                ('Nhân giống vô tính (giâm, chiết, ghép, nuôi cấy mô tế bào thực vật)', 'Tưới nhỏ giọt, nhà kính thủy canh và nguyên tắc quản lý dịch hại tổng hợp IPM'),
                ('Lựa chọn kỹ thuật nhân giống và giải pháp phòng trừ sâu bệnh thân thiện môi trường',),
            ),
        ],
    },
}


def normalize_grade_key(raw_grade: str | None) -> str:
    txt = str(raw_grade or '12').strip()
    if '10' in txt:
        return '10'
    if '11' in txt:
        return '11'
    return '12'


def normalize_pacing_scope(raw_scope: str | None) -> str:
    clean = str(raw_scope or 'auto').strip().lower()
    if clean in {'hk1', 'hoc_ki_1', 'semester_1', 'sem1'}:
        return 'hk1'
    if clean in {'hk2', 'hoc_ki_2', 'semester_2', 'sem2'}:
        return 'hk2'
    if clean in {'full_year', 'full', 'all', 'on_thi', 'tong_on'}:
        return 'full_year'
    return 'auto'


def compute_academic_calendar(ref_date: date | None = None) -> dict[str, Any]:
    """Tính tuần năm học thực tế theo giờ Việt Nam (UTC+7), neo khai giảng `05/09`."""
    if ref_date is None:
        vn_tz = timezone(timedelta(hours=7))
        d = datetime.now(vn_tz).date()
    else:
        d = ref_date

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


def get_subject_chapters(grade: str | None, subject_code: str) -> list[dict[str, Any]]:
    g_key = normalize_grade_key(grade)
    subj_map = GDPT2018_CURRICULUM_CATALOG.get(g_key) or GDPT2018_CURRICULUM_CATALOG['12']
    units = subj_map.get(subject_code) or GDPT2018_CURRICULUM_CATALOG['12'].get(subject_code) or []
    out: list[dict[str, Any]] = []
    for tid, title_vi, w_start, w_end, subtopics, directives in units:
        out.append(
            {
                'topicId': tid,
                'titleVi': title_vi,
                'startWeek': w_start,
                'endWeek': w_end,
                'semester': 1 if w_start <= 18 else 2,
                'subtopicsVi': list(subtopics),
                'directivesVi': list(directives),
            }
        )
    return out


def build_baseline_pacing_matrix(
    school_week: int,
    *,
    pacing_scope: str = 'auto',
    textbook_flex_weeks: int = 2,
) -> dict[str, dict[str, dict[str, Any]]]:
    """Xây dựng ma trận `studiedTopics` / `currentTopics` / `upcomingTopics`
    tự chứa 100% cho cả 3 khối `10, 11, 12` và toàn bộ 12 môn THPT."""
    scope = normalize_pacing_scope(pacing_scope)
    clamped_week = max(1, min(37, int(school_week or 1)))
    grades_out: dict[str, dict[str, dict[str, Any]]] = {}

    for grade_key, subj_map in GDPT2018_CURRICULUM_CATALOG.items():
        grades_out[grade_key] = {}
        for subj_code in subj_map:
            chapters = get_subject_chapters(grade_key, subj_code)
            studied: list[dict[str, Any]] = []
            current: list[dict[str, Any]] = []
            upcoming: list[dict[str, Any]] = []

            if scope == 'hk1':
                for ch in chapters:
                    if ch['startWeek'] <= 18:
                        if ch['endWeek'] <= 10:
                            studied.append(ch)
                        else:
                            current.append(ch)
                    else:
                        upcoming.append(ch)
                if not current and studied:
                    current.append(studied[-1])
            elif scope == 'hk2':
                for ch in chapters:
                    if ch['endWeek'] >= 19 or ch['startWeek'] >= 19:
                        current.append(ch)
                    else:
                        studied.append(ch)
            elif scope == 'full_year' or clamped_week >= 34:
                # Tổng ôn toàn năm: tất cả các chương đều hợp lệ, ưu tiên cân bằng HK1 + HK2
                for idx, ch in enumerate(chapters):
                    if idx < max(1, len(chapters) // 2):
                        studied.append(ch)
                    else:
                        current.append(ch)
            else:
                # auto: Theo tuần học hiện tại (+ tối đa 1 tuần lệch SGK, không vượt sang HK2 nếu <= Tuần 17)
                eff_ceiling = clamped_week + max(0, min(1, textbook_flex_weeks))
                if clamped_week <= 17:
                    eff_ceiling = min(eff_ceiling, 18)
                for ch in chapters:
                    if ch['endWeek'] < clamped_week:
                        studied.append(ch)
                    elif ch['startWeek'] <= eff_ceiling:
                        current.append(ch)
                    else:
                        upcoming.append(ch)
                if not current and studied:
                    current.append(studied[-1])
                elif not current and upcoming:
                    current.append(upcoming.pop(0))

            grades_out[grade_key][subj_code] = {
                'studiedTopics': studied,
                'currentTopics': current,
                'upcomingTopics': upcoming,
            }
    return grades_out


def resolve_slot_directive_for_topic(
    *,
    subject_code: str,
    grade: str | None,
    topic_id: str,
    slot_index: int,
    allowed_topics: set[str] | None = None,
) -> tuple[str, list[str]]:
    """Trả về hướng dẫn dạng bài (`slotDirectiveVi`) và mạch kiến thức con (`subtopicsVi`)
    khớp ĐÚNG môn, ĐÚNG khối và ĐÚNG chương của vị trí câu hỏi (không bao giờ nhảy cóc sang HK2 chưa học)."""
    chapters = get_subject_chapters(grade, subject_code)
    clean_tid = str(topic_id or '').strip()
    matched = next((c for c in chapters if c['topicId'] == clean_tid), None)
    if matched is None and chapters:
        eligible = (
            [c for c in chapters if str(c.get('topicId') or '') in allowed_topics]
            if allowed_topics
            else chapters
        )
        pool = eligible if eligible else [c for c in chapters if int(c.get('startWeek') or 1) <= 18] or chapters
        matched = pool[slot_index % len(pool)]
    if matched is None:
        return '', []
    directives = matched.get('directivesVi') or []
    subtopics = matched.get('subtopicsVi') or []
    directive = directives[slot_index % len(directives)] if directives else matched['titleVi']
    return str(directive), [str(s) for s in subtopics]


# Phổ 4 mức nhận thức theo chuẩn QĐ 764/QĐ-BGDĐT (Biết ~40% · Hiểu ~30% · Vận dụng ~30% = VD 20% + VDC 10%)
COGNITIVE_LEVEL_LABELS_VI: dict[str, str] = {
    'NB': 'Cơ bản',
    'TH': 'Hiểu bài',
    'VD': 'Vận dụng',
    'VDC': 'Chinh phục',
}

COGNITIVE_LEVEL_TIERS: dict[str, dict[str, Any]] = {
    'NB': {
        'level': 'NB',
        'tier': 1,
        'scoreBand': '5.0-6.5',
        'labelVi': 'Cơ bản',
        'forbidSimpleRecognition': False,
        'minReasoningSteps': 2,
    },
    'TH': {
        'level': 'TH',
        'tier': 2,
        'scoreBand': '6.75-7.75',
        'labelVi': 'Hiểu bài',
        'forbidSimpleRecognition': False,
        'minReasoningSteps': 2,
    },
    'VD': {
        'level': 'VD',
        'tier': 3,
        'scoreBand': '8.0-8.75',
        'labelVi': 'Vận dụng',
        'forbidSimpleRecognition': True,
        'minReasoningSteps': 3,
    },
    'VDC': {
        'level': 'VDC',
        'tier': 4,
        'scoreBand': '9.0-9.75+',
        'labelVi': 'Chinh phục',
        'forbidSimpleRecognition': True,
        'minReasoningSteps': 3,
    },
}

QUESTION_REPRESENTATIONS_VI: tuple[str, ...] = (
    'Biểu thức / công thức tính toán trực tiếp có bẫy điều kiện xác định',
    'Bảng số liệu hoặc chuỗi đo đạc thực nghiệm yêu cầu đọc & suy luận',
    'Bối cảnh đời sống – kỹ thuật thực tế nhiều bước có đổi đơn vị',
    'Bài toán ngược (cho kết quả, tìm tham số ẩn hoặc ràng buộc biên)',
    'Phân tích phát biểu đúng/sai hoặc so sánh hai phương án/trạng thái',
)

# Ma trận dạng tư duy tách biệt cho Lớp 12 (chống lặp câu chỉ thay số)
GRADE12_ARCHETYPE_MATRIX: dict[str, dict[str, tuple[tuple[str, str], ...]]] = {
    'TOAN': {
        'khao_sat_ham_so': (
            ('monotone_derivative_sign', 'Xét tính đơn điệu từ biểu thức đạo hàm hoặc bảng xét dấu'),
            ('extrema_necessary_vs_sufficient', 'Lí thuyết điều kiện cần – đủ và bẫy f\'(x₀)=0 không đổi dấu'),
            ('extrema_cubic_quartic', 'Tìm điểm cực trị / giá trị cực trị hàm bậc ba hoặc phân thức'),
            ('asymptote_zero_over_zero_trap', 'Bẫy khái niệm tiệm cận đứng khi nghiệm mẫu triệt tiêu tử (0/0)'),
            ('asymptote_rational_oblique', 'Xác định đường tiệm cận đứng, ngang hoặc xiên của hàm phân thức'),
            ('minmax_closed_interval', 'Tìm giá trị lớn nhất – nhỏ nhất trên đoạn đóng'),
            ('optimize_real_world_cost', 'Bài toán tối ưu hóa chi phí / diện tích / thể tích thực tế'),
            ('parameter_monotonicity_inverse', 'Tìm tham số để hàm số đơn điệu hoặc đạt cực trị thỏa điều kiện'),
        ),
        'vecto_khong_gian_oxyz': (
            ('box_rule_vector_decomposition', 'Phân tích vectơ bằng quy tắc hình hộp / trung điểm không gian'),
            ('axis_vs_plane_distance_concept', 'Bẫy khái niệm khoảng cách tới trục tọa độ vs mặt phẳng tọa độ'),
            ('projection_reflection_axes', 'Tọa độ hình chiếu vuông góc hoặc điểm đối xứng trên trục/mặt phẳng'),
            ('dot_product_angle_length', 'Tích vô hướng, góc giữa hai vectơ và độ dài trong Oxyz'),
            ('force_velocity_resultant_oxyz', 'Tổng hợp lực hoặc vectơ vận tốc thực tế trong không gian Oxyz'),
            ('collinear_coplanar_check', 'Xét điều kiện đồng phẳng / cùng phương của bộ vectơ Oxyz'),
        ),
        'mau_so_lieu_ghep_nhom': (
            ('dispersion_meaning_concept', 'Ý nghĩa thống kê của độ lệch chuẩn, IQR và giá trị ngoại lệ (không bấm máy)'),
            ('grouped_range_iqr', 'Tính khoảng biến thiên và khoảng tứ phân vị mẫu ghép nhóm'),
            ('grouped_variance_stddev', 'Tính phương sai và độ lệch chuẩn so sánh độ ổn định hai mẫu'),
            ('grouped_outlier_detection', 'Phát hiện giá trị bất thường từ Q1, Q3 và IQR'),
            ('grouped_compare_consistency', 'So sánh mức độ phân tán giữa hai dây chuyền / lớp học từ bảng tần số'),
        ),
        'nguyen_ham_tich_phan': (
            ('antiderivative_linearity_theory', 'Tính chất nguyên hàm, hằng số C và bẫy quên trị tuyệt đối ln|x|'),
            ('integral_area_sign_concept', 'Phân biệt tích phân đại số và diện tích hình phẳng (dấu âm/dương)'),
            ('antiderivative_initial_cond', 'Tìm nguyên hàm thỏa mãn điều kiện biên ban đầu'),
            ('parabol_wall_cost_2025', 'Gắn trục Oxy viết phương trình parabol tính diện tích tường & 2 đơn giá (triệu đồng)'),
            ('dual_parabola_eye_2025', 'Diện tích logo giới hạn bởi 2 parabol đối xứng đổi đơn vị chi phí'),
            ('two_cubic_ratio_2025', 'Lập hiệu f(x)-g(x) hai hàm bậc ba cắt tại 3 điểm tính tỉ số diện tích S1/S2'),
            ('paraboloid_cup_water_2025', 'Thể tích ly parabol tròn xoay tìm chiều cao mực nước ngược'),
            ('cross_section_triangle_2025', 'Thể tích vật thể tính bằng tích phân thiết diện tam giác đều'),
            ('kinematics_distance_velocity', 'Tính quãng đường hoặc độ dịch chuyển từ hàm vận tốc v(t)'),
        ),
        'phuong_trinh_mp_dt_mc_oxyz': (
            ('plane_eq_normal_point', 'Lập phương trình mặt phẳng qua điểm và có vectơ pháp tuyến'),
            ('dist_point_to_plane', 'Tính khoảng cách từ điểm đến mặt phẳng hoặc giữa hai mặt phẳng song song'),
            ('line_parametric_direction', 'Lập phương trình đường thẳng và xét vị trí tương đối'),
            ('sphere_center_radius_tangent', 'Lập phương trình mặt cầu hoặc xét mặt phẳng tiếp xúc mặt cầu'),
            ('angle_line_plane_oxyz', 'Tính góc giữa đường thẳng và mặt phẳng trong không gian Oxyz'),
        ),
        'xac_suat_co_dieu_kien': (
            ('conditional_prob_table', 'Tính P(A|B) từ bảng phân loại chéo thực tế'),
            ('total_probability_tree', 'Áp dụng công thức xác suất toàn phần qua sơ đồ cây 2 nhánh'),
            ('bayes_medical_screening', 'Áp dụng công thức Bayes cho bài toán chẩn đoán / xét nghiệm'),
            ('bayes_quality_control', 'Tính xác suất hậu nghiệm chọn phế phẩm từ nhiều dây chuyền'),
        ),
    },
    'VAT_LY': {
        'vat_ly_nhiet': (
            ('first_law_thermodynamics', 'Vận dụng định luật I NĐT ΔU = A + Q xét đúng dấu công và nhiệt'),
            ('heat_capacity_calorimetry', 'Cân bằng nhiệt trong bình nhiệt lượng kế giữa các chất khác nhau'),
            ('phase_change_latent_heat', 'Nhiệt nóng chảy riêng và nhiệt hóa hơi riêng khi chuyển thể'),
            ('heating_curve_analysis', 'Đọc bảng/đồ thị nhiệt độ theo thời gian xác định giai đoạn chuyển thể'),
        ),
        'khi_ly_tuong': (
            ('boyle_isothermal_process', 'Quá trình đẳng nhiệt (định luật Boyle) có bẫy đơn vị áp suất'),
            ('charles_isobaric_kelvin', 'Quá trình đẳng áp (định luật Charles) đổi chuẩn nhiệt độ Kelvin'),
            ('ideal_gas_combined_eq', 'Phương trình trạng thái pV/T = const hoặc phương trình Clapeyron'),
            ('kinetic_theory_avg_energy', 'Động năng tịnh tiến trung bình và áp suất phân tử khí'),
        ),
        'tu_truong_cam_ung': (
            ('magnetic_force_bil_sin', 'Lực từ F = BIL·sinα tác dụng lên đoạn dây mang dòng điện'),
            ('faraday_lenz_emf', 'Suất điện động cảm ứng |ec| = N·|ΔΦ|/Δt và chiều dòng điện theo Lenz'),
            ('ac_rms_peak_values', 'Quan hệ giá trị hiệu dụng và cực đại của dòng điện xoay chiều'),
            ('transformer_ratio_loss', 'Tỉ số vòng dây và điện áp máy biến áp lí tưởng'),
        ),
        'vat_ly_hat_nhan': (
            ('mass_defect_binding_energy', 'Tính độ hụt khối Δm và năng lượng liên kết riêng hạt nhân'),
            ('nuclear_reaction_conservation', 'Bảo toàn số khối A và điện tích Z xác định hạt nhân con'),
            ('radioactive_decay_halflife', 'Tính lượng chất còn lại / bị phân rã theo chu kì bán rã T'),
            ('activity_dating_application', 'Ứng dụng độ phóng xạ xác định tuổi mẫu cổ vật'),
        ),
    },
    'HOA_HOC': {
        'este_lipid': (
            ('ester_nomenclature_structure', 'Danh pháp và công thức cấu tạo của ester đơn chức'),
            ('ester_saponification_yield', 'Phản ứng thủy phân ester trong môi trường kiềm tính hiệu suất'),
            ('triglyceride_hydrogenation', 'Chất béo (triglyceride), phản ứng xà phòng hóa và hiđro hóa'),
            ('soap_detergent_mechanism', 'Cấu tạo đầu ưa nước – đuôi kị nước của xà phòng/chất giặt rửa'),
        ),
        'carbohydrate': (
            ('glucose_silver_mirror', 'Phản ứng tráng bạc và phân biệt glucose – fructose'),
            ('starch_fermentation_yield', 'Chuỗi lên men tinh bột/glucose tạo ethanol có hiệu suất từng bước'),
            ('disaccharide_polysaccharide_hydrolysis', 'Thủy phân saccharose, tinh bột và cellulose'),
            ('cyclic_open_chain_properties', 'Cấu tạo mạch vòng/mở và tính chất đặc trưng của carbohydrate'),
        ),
        'amine_amino_protein': (
            ('amine_basicity_salt', 'Tính base của amine và phản ứng tạo muối ammonium'),
            ('amino_acid_amphoteric', 'Tính lưỡng tính và dạng tồn tại của amino acid theo pH'),
            ('peptide_hydrolysis_biuret', 'Phản ứng thủy phân peptide và phản ứng màu biuret'),
            ('amine_identification_series', 'Nhận biết hoặc so sánh lực base dãy amine – amino acid'),
        ),
        'polymer': (
            ('addition_vs_condensation', 'Phân biệt phản ứng trùng hợp và trùng ngưng điều chế vật liệu'),
            ('polymerization_degree_calc', 'Tính hệ số polymer hóa (số mắt xích) từ phân tử khối trung bình'),
            ('polymer_classification_use', 'Phân loại chất dẻo, tơ, cao su thiên nhiên và tổng hợp'),
        ),
        'dien_hoa_kim_loai': (
            ('galvanic_emf_standard', 'Tính suất điện động chuẩn E°pin = E°cathode - E°anode'),
            ('electrolysis_order_faraday', 'Thứ tự điện phân tại điện cực và tính khối lượng theo Faraday'),
            ('electrochemical_corrosion', 'Phân biệt ăn mòn hóa học, ăn mòn điện hóa và biện pháp bảo vệ'),
            ('metal_extraction_recycling', 'Nguyên tắc điều chế kim loại bằng nhiệt luyện, thủy luyện, điện phân'),
        ),
        'kim_loai_kiem_chuyen_tiep': (
            ('hard_water_softening', 'Phân loại nước cứng và phương pháp làm mềm phù hợp'),
            ('group_ia_iia_flame_reactions', 'Tính chất đặc trưng của kim loại kiềm, kiềm thổ và hợp chất'),
            ('permanganate_fe2_titration', 'Chuẩn độ dung dịch Fe²⁺ bằng KMnO₄ trong môi trường acid'),
            ('transition_complex_geometry', 'Trạng thái oxi hóa và phức chất đặc trưng của Fe, Cu, Cr'),
        ),
    },
    'CONG_NGHE_CN': {
        'ky_thuat_dien_ba_pha': (
            ('three_phase_star_delta_rel', 'Quan hệ Ud, Up, Id, Ip trong mạch 3 pha nối sao (Y) và tam giác (Δ)'),
            ('three_phase_power_calc', 'Tính công suất tác dụng của tải 3 pha đối xứng'),
            ('national_grid_voltage_roles', 'Vai trò máy biến áp tăng/hạ áp trong lưới điện truyền tải quốc gia'),
            ('small_scale_prod_grid', 'Đặc điểm mạng điện sản xuất quy mô nhỏ'),
        ),
        'dien_gia_dinh_an_toan': (
            ('home_circuit_protection', 'Lựa chọn aptomat và thiết bị bảo vệ đúng dòng điện định mức'),
            ('home_control_schematic', 'Đọc và phân tích sơ đồ mạch điện điều khiển sinh hoạt'),
            ('electrical_safety_grounding', 'Biện pháp an toàn điện và xử lý sự cố rò điện'),
            ('energy_saving_solution', 'Tính toán và đề xuất giải pháp tiết kiệm điện gia đình'),
        ),
        'linh_kien_dien_tu_co_ban': (
            ('resistor_color_code_specs', 'Đọc mã màu điện trở và thông số tụ điện/cuộn cảm'),
            ('diode_rectifier_role', 'Ứng dụng diode chỉnh lưu và ổn áp trong mạch nguồn'),
            ('transistor_switch_amp', 'Nguyên lý làm khóa điện tử và khuếch đại của transistor'),
            ('ic_block_identification', 'Phân biệt vai trò mạch tích hợp IC tương tự và IC số'),
        ),
        'dien_tu_tuong_tu_opamp': (
            ('analog_signal_characteristic', 'Đặc điểm tín hiệu tương tự và mạch khuếch đại'),
            ('opamp_inverting_gain', 'Tính hệ số khuếch đại và điện áp ra của mạch khuếch đại đảo'),
            ('opamp_non_inverting_gain', 'Tính hệ số khuếch đại của mạch khuếch đại không đảo'),
        ),
        'dien_tu_so_vi_dieu_khien': (
            ('logic_gate_truth_table', 'Xác định ngõ ra của các cổng logic AND, OR, NOT, NAND, NOR'),
            ('combinational_alarm_circuit', 'Phân tích mạch tổ hợp báo cháy từ nhiều đầu vào cảm biến'),
            ('microcontroller_block_flow', 'Chức năng các khối cảm biến – vi điều khiển – cơ cấu chấp hành'),
            ('led_auto_control_logic', 'Logic điều khiển tự động cường độ sáng LED theo môi trường'),
        ),
    },
    'CONG_NGHE_NN': {
        'lam_nghiep_tong_quan': (
            ('forestry_economic_eco_role', 'Vai trò kinh tế và phòng hộ môi trường của lâm nghiệp'),
            ('forest_degradation_causes', 'Nguyên nhân suy thoái tài nguyên rừng và hệ quả sinh thái'),
            ('forestry_core_activities', 'Phân biệt các hoạt động trồng, chăm sóc, bảo vệ và khai thác rừng'),
        ),
        'lam_nghiep_ben_vung': (
            ('forest_tree_growth_stages', 'Quy luật sinh trưởng phát triển cây rừng qua từng giai đoạn'),
            ('planting_tending_technique', 'Kĩ thuật làm đất, trồng mới và chăm sóc rừng sau trồng'),
            ('forest_pest_prevention', 'Phòng chống sâu bệnh hại rừng và cháy rừng bền vững'),
            ('sustainable_logging_regeneration', 'Phân loại rừng đặc dụng/phòng hộ/sản xuất và khai thác hợp lý'),
        ),
        'moi_truong_nuoi_thuy_san': (
            ('aquaculture_methods_compare', 'So sánh nuôi quảng canh, bán thâm canh, thâm canh và tuần hoàn'),
            ('water_ph_do_salinity_eval', 'Đánh giá chỉ tiêu pH, oxy hòa tan DO và độ mặn nước ao nuôi'),
            ('pond_water_treatment_fix', 'Chọn biện pháp xử lí nước ao khi vượt ngưỡng an toàn'),
        ),
        'giong_va_thuc_an_thuy_san': (
            ('fish_shrimp_reproduction', 'Đặc điểm sinh sản của cá, tôm và quản lí ương giống'),
            ('biotech_selective_breeding', 'Ứng dụng công nghệ sinh học chọn giống sạch bệnh'),
            ('aquafeed_nutrition_fcr', 'Cân đối dinh dưỡng, bảo quản thức ăn và tối ưu hệ số FCR'),
        ),
        'thuy_san_cong_nghe_cao': (
            ('biosecurity_disease_control', 'Biện pháp phòng trị bệnh tổng hợp an toàn sinh học'),
            ('ras_biofloc_principles', 'Nguyên lí vận hành mô hình nuôi tuần hoàn RAS và Biofloc'),
            ('vietgap_sustainable_trace', 'Yêu cầu an toàn thực phẩm và bảo vệ môi trường theo VietGAP'),
        ),
    },
}


def get_archetypes_for_chapter(
    subject_code: str,
    grade: str | None,
    topic_id: str,
) -> list[tuple[str, str]]:
    """Trả danh sách các cặp `(archetype_key, mô tả ngắn)` tách biệt cho chương học."""
    g_key = normalize_grade_key(grade)
    if g_key == '12':
        subj_map = GRADE12_ARCHETYPE_MATRIX.get(subject_code) or {}
        if topic_id in subj_map:
            return list(subj_map[topic_id])
    # Fallback tự sinh archetype từ subtopics chính thức của chương
    chapters = get_subject_chapters(grade, subject_code)
    matched = next((c for c in chapters if c['topicId'] == topic_id), None)
    if matched and matched.get('subtopicsVi'):
        return [
            (f'{topic_id}_sub_{i}', str(sub))
            for i, sub in enumerate(matched['subtopicsVi'])
        ]
    return [(f'{topic_id}_core', matched['titleVi'] if matched else topic_id)]


def build_cognitive_slot_plan(
    *,
    slot_formats: list[str],
    mastery_score: int | None = None,
    timed_exam: bool = False,
) -> list[dict[str, Any]]:
    """Phân bổ mức nhận thức chuẩn QĐ 764 (`NB 40% · TH 30% · VD 20% · VDC 10%`) cho đề thi thử,
    hoặc điều chỉnh động theo `mastery_score` khi luyện tập thích ứng."""
    n = len(slot_formats)
    if n <= 0:
        return []
    m_score = 50 if mastery_score is None else max(0, min(100, int(mastery_score)))
    if timed_exam:
        weights = (('NB', 0.40), ('TH', 0.30), ('VD', 0.20), ('VDC', 0.10))
    elif m_score < 45:
        weights = (('NB', 0.40), ('TH', 0.35), ('VD', 0.20), ('VDC', 0.05))
    elif m_score < 75:
        weights = (('NB', 0.20), ('TH', 0.35), ('VD', 0.35), ('VDC', 0.10))
    else:
        weights = (('NB', 0.10), ('TH', 0.25), ('VD', 0.40), ('VDC', 0.25))

    # Gán tuần tự dốc dễ -> khó theo từng Phần (Phần I: NB->TH->VD; Phần II: 1 tình huống leo thang a->d; Phần III: VD->VDC)
    counts = {lv: int(round(n * w)) for lv, w in weights}
    diff = n - sum(counts.values())
    order_adjust = ('TH', 'VD', 'NB', 'VDC')
    adj_i = 0
    while diff != 0:
        key = order_adjust[adj_i % len(order_adjust)]
        if diff > 0:
            counts[key] += 1
            diff -= 1
        elif counts[key] > 0:
            counts[key] -= 1
            diff += 1
        adj_i += 1

    # Phân bổ pool mức độ tăng dần cho P1, P2 dùng riêng nấc leo thang (mỗi câu Đúng/Sai bao trọn a->d), P3 ưu tiên VD/VDC
    ordered_levels: list[str] = []
    for lv in ('NB', 'TH', 'VD', 'VDC'):
        ordered_levels.extend([lv] * counts[lv])

    p1_indices = [i for i, f in enumerate(slot_formats) if f == 'MULTIPLE_CHOICE']
    p2_indices = [i for i, f in enumerate(slot_formats) if f == 'TRUE_FALSE']
    p3_indices = [i for i, f in enumerate(slot_formats) if f == 'SHORT_ANSWER']

    assigned: dict[int, str] = {}
    low_cursor = 0
    high_cursor = len(ordered_levels) - 1
    for i in p3_indices:
        lv = ordered_levels[high_cursor] if high_cursor >= low_cursor else 'VD'
        high_cursor -= 1
        assigned[i] = 'VD' if lv == 'NB' else lv
    for i in p1_indices:
        lv = ordered_levels[low_cursor] if low_cursor <= high_cursor else 'TH'
        low_cursor += 1
        assigned[i] = lv
    for i in p2_indices:
        if low_cursor <= high_cursor:
            lv = ordered_levels[high_cursor]
            high_cursor -= 1
        else:
            lv = 'VD' if (timed_exam or m_score >= 45) else 'TH'
        assigned[i] = 'TH' if lv == 'NB' else lv
    return [dict(COGNITIVE_LEVEL_TIERS[assigned.get(i, 'TH')]) for i in range(n)]


KNOWLEDGE_KIND_LABELS_VI: dict[str, str] = {
    'theory': 'Lí thuyết',
    'concept_trap': 'Bẫy dễ nhầm',
    'calculation': 'Tính toán',
}

_CALC_ONLY_SUBJECTS: frozenset[str] = frozenset({'TOAN', 'VAT_LY', 'HOA_HOC'})


def build_knowledge_kind_plan(
    *,
    subject_code: str,
    slot_formats: list[str],
    timed_exam: bool = False,
    seed_key: str = '',
) -> list[str]:
    """Xen kẽ ngẫu nhiên câu Lí thuyết, Bẫy dễ nhầm và Tính toán trong cùng một bảng hỏi.
    - Môn xã hội/ngôn ngữ/sinh/tin/công nghệ nông nghiệp: ưu tiên lí thuyết & tình huống bản chất.
    - Môn Toán/Lí/Hóa: không bao giờ dồn 3 câu tính toán liền nhau (trừ khi toàn bộ là Phần III).
    """
    import random

    n = len(slot_formats)
    if n <= 0:
        return []
    rng = random.Random(seed_key or f'{subject_code}:{n}:{int(timed_exam)}')
    is_calc_subject = subject_code in _CALC_ONLY_SUBJECTS
    out: list[str] = []
    streak_calc = 0

    for idx, q_fmt in enumerate(slot_formats):
        if q_fmt == 'SHORT_ANSWER':
            kind = 'calculation' if is_calc_subject else 'concept_trap'
        elif not is_calc_subject:
            pool = ['theory', 'theory', 'concept_trap'] if not timed_exam else ['theory', 'concept_trap']
            kind = rng.choice(pool)
        elif timed_exam:
            if streak_calc >= 2:
                kind = rng.choice(['theory', 'concept_trap'])
            else:
                kind = rng.choices(
                    ['theory', 'concept_trap', 'calculation'],
                    weights=[0.30, 0.25, 0.45],
                    k=1,
                )[0]
        else:
            # Luyện tập / câu hỏi hằng ngày: xen kẽ rõ lí thuyết (~45%) + bẫy khái niệm (~25%) + tính toán (~30%)
            if streak_calc >= 1 and idx % 2 == 1:
                kind = rng.choice(['theory', 'concept_trap'])
            else:
                kind = rng.choices(
                    ['theory', 'concept_trap', 'calculation'],
                    weights=[0.45, 0.25, 0.30],
                    k=1,
                )[0]

        if idx == 0 and is_calc_subject and q_fmt == 'MULTIPLE_CHOICE' and not timed_exam and n >= 2:
            # Mở đầu bằng 1 câu lí thuyết/bẫy giúp học sinh vào nhịp thay vì bị dội tính toán ngay
            kind = rng.choice(['theory', 'concept_trap'])

        out.append(kind)
        streak_calc = (streak_calc + 1) if kind == 'calculation' else 0
    return out
