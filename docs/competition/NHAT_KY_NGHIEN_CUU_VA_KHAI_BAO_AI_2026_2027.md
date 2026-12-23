# NHẬT KÝ NGHIÊN CỨU VÀ MINH CHỨNG DỮ LIỆU (PHỤ LỤC 6)
*(Bắt buộc đối với các hoạt động nghiên cứu thực hiện từ ngày 30/9/2026 theo Thông tư 84/2026/TT-BGDĐT và Công văn 6068/SGDĐT-GDTrH&HSSV)*

---

## I. THÔNG TIN CHUNG

- **Tên dự án dự thi:** MindClock — Hệ thống báo thức tỉnh não, Quán học 2D giữ chuỗi nhóm và ôn tập cá nhân hóa cho học sinh trung học phổ thông
- **Lĩnh vực dự thi:** Công nghệ thông tin
- **Họ và tên học sinh/nhóm trưởng:** Nguyễn Duy Quang (Lớp 12/20)
- **Họ và tên thành viên:** Nguyễn Minh Hoàng Long (Lớp 12/20)
- **Họ và tên người hướng dẫn nghiên cứu 1:** `[Điền họ tên Giáo viên hướng dẫn]`
- **Cơ sở giáo dục phổ thông:** `[Điền tên trường THPT]` *(Lưu ý: Tệp 1 `HO SO 1.pdf` có ghi tên trường/tên học sinh theo mẫu Phụ lục 6; tuyệt đối KHÔNG đưa tên trường/tên học sinh vào Tệp 2 `HO SO 2.pdf` và `POSTER.pdf`)*
- **Đơn vị dự thi:** `[Điền tên đơn vị dự thi]`
- **Thời gian thực hiện:** Từ ngày `20/10/2026` đến ngày `08/12/2026` *(kết thúc nghiên cứu trước hạn nộp hồ sơ dự thi tối thiểu 02 ngày theo quy định)*

---

## II. NHẬT KÝ THỰC HIỆN

| TT | Ngày | Nội dung công việc | Địa điểm thực hiện | Người thực hiện | Minh chứng | Kết quả | Xác nhận của GVHD *(>= 1 lần/tháng)* |
| :---: | --- | --- | --- | --- | --- | --- | :---: |
| 1 | 20/10/2026 | Xác định đề tài, bài toán quản lý thời gian tự học THPT, 6 tiêu chí thiết kế & lập kế hoạch nghiên cứu MindClock | Trường / Tại nhà | Nguyễn Duy Quang, Nguyễn Minh Hoàng Long | Bản kế hoạch nghiên cứu & tiêu chí | Hoàn thành; thông qua định hướng ban đầu | *Ký xác nhận Tháng 10/2026* |
| 2 | 21/10/2026 – 23/10/2026 | Thiết kế kiến trúc hệ thống (Flutter, Kotlin, FastAPI, PostgreSQL) & đặc tả sản phẩm | Tại nhà | Nguyễn Duy Quang | Bộ tài liệu `docs/01-product/`, `docs/02-engineering/` | Hoàn thành kiến trúc tách lớp cục bộ & máy chủ | |
| 3 | 24/10/2026 – 25/10/2026 | Thiết kế giao diện nguyên mẫu UI/UX trên Figma & bộ tài nguyên trực quan | Trường / Tại nhà | Nguyễn Minh Hoàng Long | Nguyên mẫu Figma & bộ ảnh tài nguyên `app/assets/` | Hoàn thành bộ khung màn hình chính | |
| 4 | 26/10/2026 – 02/11/2026 | Phát triển lõi ứng dụng Android Flutter, lịch báo thức cục bộ `AlarmManager` & dịch vụ phát chuông ngoại tuyến | Phòng Lab / Tại nhà | Nguyễn Duy Quang | Mã nguồn `app/`, `AlarmRingService.kt` (`12/12` test Kotlin đạt) | Chuông chạy cục bộ ổn định khi tắt mạng | |
| 5 | 03/11/2026 – 10/11/2026 | Xây dựng máy chủ FastAPI, cơ sở dữ liệu PostgreSQL, quản lý lịch học & hồ sơ tiến độ | Phòng Lab / Tại nhà | Nguyễn Duy Quang | Mã nguồn `services/api/`, migration scripts | Hoàn thành API xác thực, lịch học & tính điểm | |
| 6 | 11/11/2026 – 13/11/2026 | Thu thập, thống kê & trích xuất chỉ mục khuôn mẫu cấu trúc từ bộ dữ liệu `VNHSGE` (`17.054` mục / 9 môn) | Phòng Lab / Tại nhà | Nguyễn Duy Quang, Nguyễn Minh Hoàng Long | `data/sources/registry.json`, `vnhsge_blueprint_index.json` | Chỉ mục `406` tệp (`13.627` train / `1.730` eval / `1.697` test), `0%` nguyên văn | |
| 7 | 14/11/2026 – 15/11/2026 | Xây dựng quy tắc sư phạm cho cố vấn AI (chỉ gợi mở 3–4 bước, không giải hộ) & bảng tiêu chí chấm | Phòng Lab / Tại nhà | Nguyễn Duy Quang, Nguyễn Minh Hoàng Long | Cấu hình prompt AI & bảng tiêu chí đánh giá | Giảm rò đáp án sớm, tăng độ bám chuẩn chương trình | |
| 8 | 16/11/2026 – 21/11/2026 | Khảo sát thực trạng `202` phiếu THPT; chạy đối chứng `28` tình huống đánh giá AI & kiểm thử tích hợp | Trường / Phòng Lab | Nguyễn Minh Hoàng Long, Nguyễn Duy Quang | Dữ liệu khảo sát (`202` phiếu), biểu đồ `fig_01`, `fig_02` | Đạt `4,89–5,00/5,00` điểm sư phạm AI; `202` phiếu hợp lệ | *Ký xác nhận Tháng 11/2026* |
| 9 | 22/11/2026 – 04/12/2026 | Xây dựng Quán học 2D Godot 4.3, đề 3 phần THPT, sân Đấu Boss 9 môn & chống lặp câu hỏi | Phòng Lab / Tại nhà | Nguyễn Duy Quang, Nguyễn Minh Hoàng Long | `game_godot/`, ảnh chụp OpenGL `t135–t139` | Hoàn thiện luồng giải đề 3 phần, bảng chữa đề & Co-op | |
| 10 | 05/12/2026 | Nối sống Gemini AI qua cầu HTTP native, tách **Phòng tự học một mình 2 chế độ** (`25p/5p` & `45–90p`), đồng hồ bám giờ thật, cửa hàng trang trí & khiên giữ chuỗi | Phòng Lab / Tại nhà | Nguyễn Duy Quang, Nguyễn Minh Hoàng Long | `pytest`, `flutter test`, Docker live check, ảnh `t140_01–06` | Hệ thống chạy thực tế mượt mà trên Android & Web | |
| 11 | 06/12/2026 – 07/12/2026 | Nâng cấp báo thức tăng âm lượng tự tắt sau 15 phút (bỏ nút dừng khẩn cấp miễn phí ở chế độ thử thách); bổ sung **Hồ sơ Lỗi sai & Ưu điểm**, **Bộ đề chuyển 60/40**, **chống khoanh bừa `< 2,5s`** và **giọng nói tiếng Việt kèm phụ đề** cho hơn 10 cố vấn bộ môn; đóng gói APK `86,1 MB` | Phòng Lab / Tại nhà | Nguyễn Duy Quang, Nguyễn Minh Hoàng Long | `tasks/T148*`–`T150*`, `flutter test` (`16/16`), `pytest` (`23/23`), APK `86,1 MB` | Giọng nói cố vấn + Bộ đề cá nhân hóa chạy thực tế trên máy chủ trực tuyến | |
| 12 | 08/12/2026 | Hoàn thiện trải nghiệm người học: làm sạch thuật ngữ kỹ thuật trên màn hình học sinh, bổ sung **tự vẽ hình minh họa trực quan** (đồ thị/Oxyz/bảng biến thiên/dao động), đề **12–22 câu đua tốc độ & bảng xếp hạng nhóm**, **chuông hẹn giờ học nhóm** (tách Chuỗi cá nhân vs Chuỗi nhóm) và phong cách Quán học 2D sáng ấm; rà soát hồ sơ & Poster 4 trang | Trường / Tại nhà | Nguyễn Duy Quang, Nguyễn Minh Hoàng Long | `tasks/T151*`, `docs/competition/`, Poster Canva 4 trang | Hoàn thiện đồng bộ bộ tính năng mới, báo cáo và poster trình diễn | *Ký xác nhận Tháng 12/2026* |

---

## III. KÊ KHAI CÔNG VIỆC

### 1. Nguyễn Duy Quang (Trưởng nhóm)
| Nội dung công việc | Chi tiết công việc | Minh chứng |
| --- | --- | --- |
| Thiết kế kiến trúc & Lập trình lõi ứng dụng | Thiết kế kiến trúc phân lớp Flutter/Kotlin, FastAPI/PostgreSQL, tích hợp xác thực, lõi báo thức cục bộ (tăng âm lượng, tự tắt 15 phút, chuông hẹn nhóm) và cầu nối HTTP/âm thanh native Android. | Mã nguồn `app/`, `services/api/`, `AlarmRingService.kt`, `StudySpeechBridgeHandler.kt` |
| Phát triển Engine AI, Giọng nói cố vấn & Quán học 2D | Lập trình luồng sinh đề 3 phần cá nhân hóa 60/40, tự vẽ hình minh họa vector, chống khoanh bừa, giọng đọc tiếng Việt kèm phụ đề cho 10+ cố vấn và không gian Quán học 2D + Đấu Boss 9 môn trên Godot 4.3. | `question_generator.py`, `learning_profile_service.py`, `speech_service.py`, `question_diagram_card.dart`, `game_godot/` |
| Kiểm thử tự động, Triển khai & Đóng gói | Chạy kiểm thử `pytest`, `flutter test` (`16/16`), Gradle Kotlin, Godot Headless (`GODOT_HEADLESS_TEST_PASS`), triển khai máy chủ trực tuyến và đóng gói APK phát hành (`86,1 MB`). | Logs kiểm thử `tasks/T148*`–`T151*` |

### 2. Nguyễn Minh Hoàng Long (Thành viên)
| Nội dung công việc | Chi tiết công việc | Minh chứng |
| --- | --- | --- |
| Khảo sát nhu cầu & Thống kê số liệu | Thu thập, rà soát chất lượng dữ liệu `202` phiếu khảo sát học sinh THPT (`100` lớp 12, `99` lớp 10–11, `3` THCS) và tổng hợp biểu đồ thực trạng thời gian tự học. | Tệp dữ liệu khảo sát (`202` phiếu), `fig_01_survey_202.png` |
| Thiết kế UI/UX, Làm sạch ngôn ngữ & Sư phạm AI | Thiết kế giao diện Figma, rà soát ngôn ngữ hiển thị thân thiện với học sinh THPT, xây dựng bộ quy tắc sư phạm gợi mở cho cố vấn AI và chấm đối chứng `28` tình huống đánh giá. | Bảng đánh giá `28` lượt, `fig_02_ai_benchmark_28turns.png` |
| Hoàn thiện báo cáo, Nhật ký & Poster dự thi | Biên tập báo cáo dự thi, đối chiếu quy chế ẩn danh và thiết kế bộ Poster 4 trang trực quan phục vụ trình bày. | Báo cáo KHKT, Nhật ký nghiên cứu & Poster 4 trang |

### 3. Người hướng dẫn nghiên cứu 1
| Họ và tên | Đơn vị | Email | Điện thoại |
| --- | --- | --- | --- |
| `[Điền họ tên GVHD]` | `[Trường THPT]` | `[Email GVHD]` | `[SĐT GVHD]` |
| **Mối quan hệ với học sinh** | **Chuyên môn được đào tạo** | **Những công việc đã làm để hỗ trợ học sinh** | **Thời gian hỗ trợ** |
| Giáo viên hướng dẫn | `[Tin học / Chuyên môn phù hợp]` | Hướng dẫn phương pháp nghiên cứu khoa học, rà soát tính liêm chính khoa học, kiểm tra định kỳ nhật ký nghiên cứu và góp ý kiểm chứng dữ liệu. | `20/10/2026 – 08/12/2026` |

### 7. Hỗ trợ có trả phí
- Học sinh và/hoặc phụ huynh có phải trả chi phí cho sự hỗ trợ nào không? **Không [X]** *(Nhóm tự nghiên cứu, sử dụng hạ tầng máy tính cá nhân và hạn mức API phục vụ thử nghiệm kỹ thuật).*

---

## IV. DỮ LIỆU NGHIÊN CỨU

1. Bộ dữ liệu khảo sát thực trạng thức dậy, quản lý thời gian và tự học của học sinh THPT (`202` phiếu hợp lệ, thu thập tháng 11/2026).
2. Bộ dữ liệu đối chứng chất lượng sư phạm của cố vấn AI MindClock (`28` tình huống chuẩn hóa, `4` cấu hình đối chứng).
3. Chỉ mục khuôn mẫu cấu trúc chương trình GDPT 2018 trích xuất từ `406` tệp (`17.054` mục) `VNHSGE` (`vnhsge_blueprint_index.json`, tuyệt đối không hiển thị nguyên văn đề gốc).
4. Nhật ký kiểm thử tự động (`pytest`, `flutter test` `16/16`, Gradle `:app:testDebugUnitTest`, Godot Headless `GODOT_HEADLESS_TEST_PASS`), bản cài Android (`86,1 MB`) và bộ `16` hình ảnh/biểu đồ minh chứng thực tế (`docs/competition/images/`).

---

## V. KÊ KHAI HỒ SƠ

- [ ] 1) Ý kiến bằng văn bản của người có chuyên môn phù hợp về yếu tố rủi ro *(Dự án phần mềm giáo dục thuộc mức an toàn để thực hiện)*.
- [ ] 2) Phiếu đồng ý cung cấp thông tin/tham gia nghiên cứu (`IVd`) *(Áp dụng khi triển khai giai đoạn thí điểm 2–4 tuần có thu thập dữ liệu cá nhân trực tiếp)*.
- [ ] 3) Thí nghiệm ngoài nhà trường tại phòng thí nghiệm chuyên ngành (`IVc`) *(Không áp dụng)*.
- **4) Kê khai sử dụng công nghệ số, trí tuệ nhân tạo:**
  - [ ] a) Chỉ tra cứu thông tin, kiểm tra chính tả.
  - **[X] b) Được phép sử dụng nhưng phải khai báo theo quy định** *(Chi tiết tại Phụ lục 7 bên dưới)*.

---
---

# PHIẾU KHAI BÁO SỬ DỤNG CÔNG NGHỆ SỐ, TRÍ TUỆ NHÂN TẠO (PHỤ LỤC 7)

## I. THÔNG TIN CHUNG
- **Tên dự án dự thi:** MindClock — Hệ thống báo thức tỉnh não, Quán học 2D giữ chuỗi nhóm và ôn tập cá nhân hóa cho học sinh trung học phổ thông
- **Lĩnh vực dự thi:** Công nghệ thông tin
- **Học sinh/Trưởng nhóm:** Nguyễn Duy Quang · **Thành viên:** Nguyễn Minh Hoàng Long
- **Người hướng dẫn nghiên cứu:** `[Điền họ tên GVHD]` · **Cơ sở giáo dục:** `[Điền tên trường THPT]`

## II. KÊ KHAI SỬ DỤNG CÔNG NGHỆ SỐ, TRÍ TUỆ NHÂN TẠO

### 1. Công cụ sử dụng
| TT | Tên công cụ công nghệ số, AI | Mục đích sử dụng; nội dung sử dụng | Mức độ sử dụng | Ghi chú |
| :---: | --- | --- | --- | --- |
| 1 | **Google Gemini API** (mô hình văn bản & tổng hợp giọng nói tiếng Việt) | Tích hợp vào máy chủ của sản phẩm MindClock để: (a) đọc ảnh thời khóa biểu thành lịch nháp để học sinh xác nhận; (b) sinh đề luyện 3 phần đổi số liệu dựa trên chỉ mục khuôn mẫu và hồ sơ lỗi sai – ưu điểm; (c) đóng vai hơn 10 cố vấn từng môn gợi mở lỗi sai từng bước và phát giọng nói tiếng Việt kèm phụ đề. | Thành phần tính năng cốt lõi trong sản phẩm, có lớp kiểm soát cấu trúc, chống trùng lặp và dự phòng ngoại tuyến | Không lưu ảnh bài làm học sinh; không tự quyết điểm xếp hạng |
| 2 | **Antigravity AI Coding Agents** | Hỗ trợ gợi ý khung mã nguồn thử nghiệm, rà soát lỗi cú pháp (Flutter/Kotlin/FastAPI/GDScript), viết kịch bản kiểm thử đơn vị và rà soát trình bày tài liệu. | Công cụ hỗ trợ dưới sự kiểm soát, chỉnh sửa và nghiệm thu trực tiếp của học sinh | Học sinh trực tiếp thiết kế sản phẩm, kiểm thử và kiểm chứng |
| 3 | **Figma, Godot Engine 4.3 & Canva** | Thiết kế giao diện UI/UX, dựng không gian Quán học 2D (`MindClock Cafe`) và dàn trang Poster dự thi 4 trang. | Công cụ thiết kế và phát triển phần mềm | Học sinh tự biên tập bố cục, nội dung và logic |

### 2. Minh chứng sử dụng trí tuệ nhân tạo (Tóm tắt Nhật ký câu lệnh — Prompt Log đã xóa thông tin nhận dạng cá nhân)

**Tên công cụ:** Google Gemini API (Prompt vận hành trong hệ thống MindClock)  
**Tóm tắt các câu lệnh tiêu biểu và cơ chế kiểm soát đầu ra:**
1. **Nhóm câu lệnh sinh đề 3 phần cá nhân hóa (`question_generator.py`):**
   - *Câu lệnh tóm tắt:* *"Đóng vai chuyên gia biên soạn đề THPT cho môn `[Môn]`, lớp `[10/11/12]`, ưu tiên các chuyên đề học sinh hay nhầm lẫn hoặc vừa hỏi cố vấn. Dựa trên khung cấu trúc tham khảo (tuyệt đối không sao chép nguyên văn đề cũ), hãy sinh câu hỏi gắn bối cảnh thực tế kèm loại hình vẽ minh họa (nếu cần đồ thị/không gian/bảng biến thiên), đáp án đúng, phân tích lỗi sai từng phương án nhiễu và lời giải từng bước."*
   - *Phản hồi & Kiểm soát:* Máy chủ kiểm tra tính hợp lệ cấu trúc 3 phần, trộn ngẫu nhiên đáp án, lọc sạch nhãn kỹ thuật trước khi trả ra giao diện học sinh và đối chiếu chống trùng lặp lịch sử.
2. **Nhóm câu lệnh Cố vấn môn học gợi mở & Giọng nói tiếng Việt (`gemini_service.py`, `speech_service.py`):**
   - *Câu lệnh tóm tắt:* *"Bạn là Cố vấn môn `[Môn]` trong Quán học MindClock. Học sinh lớp `[Khối]` hỏi: `[Câu hỏi]`. Hãy trả lời ngắn gọn bằng tiếng Việt tự nhiên (3–4 câu), chỉ rõ chỗ dễ nhầm và gợi mở bước tiếp theo, tuyệt đối không làm hộ toàn bộ bài."*
   - *Phản hồi & Kiểm soát:* Phản hồi được chia thành các đoạn phụ đề tiếng Việt đồng bộ với giọng đọc âm thanh (nén gọn dưới ngưỡng truyền dẫn di động, tự chuyển về chữ khi mạng yếu); kiểm chứng trên 28 tình huống đạt `100%` đúng chuyên môn và `4,89–5,00/5,00` điểm sư phạm.
3. **Nhóm câu lệnh hỗ trợ lập trình & biên tập (`Antigravity AI Agents`):**
   - *Câu lệnh tóm tắt:* Yêu cầu viết kịch bản kiểm thử tự động cho luồng luyện đề, chống khoanh bừa, cầu nối âm thanh Android, phòng tự học tách biệt người lạ, và chuẩn hóa câu chữ giao diện hướng tới người dùng cuối. Toàn bộ mã nguồn, kết quả kiểm thử và tài liệu đều do học sinh trực tiếp chạy kiểm tra và xác nhận.

---
*………, ngày …… tháng 12 năm 2026*  
**Người hướng dẫn nghiên cứu** *(Ký, ghi rõ họ tên)* | **Học sinh/Trưởng nhóm** *(Ký, ghi rõ họ tên)* | **Thành viên** *(Ký, ghi rõ họ tên)*
