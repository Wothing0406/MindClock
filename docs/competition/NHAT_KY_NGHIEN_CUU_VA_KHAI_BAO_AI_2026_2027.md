# NHẬT KÝ NGHIÊN CỨU VÀ MINH CHỨNG DỮ LIỆU (PHỤ LỤC 6)
*(Bắt buộc đối với các hoạt động nghiên cứu thực hiện từ ngày 30/9/2026 theo Thông tư 84/2026/TT-BGDĐT và Công văn 6068/SGDĐT-GDTrH&HSSV)*

---

## I. THÔNG TIN CHUNG

- **Tên dự án dự thi:** MindClock — Hệ thống báo thức thông minh kết hợp ôn tập chủ động và không gian tự học cho học sinh trung học phổ thông
- **Lĩnh vực dự thi:** Công nghệ thông tin
- **Họ và tên học sinh/nhóm trưởng:** Nguyễn Duy Quang (Lớp 12/20)
- **Họ và tên thành viên:** Nguyễn Minh Hoàng Long (Lớp 12/20)
- **Họ và tên người hướng dẫn nghiên cứu 1:** `[Điền họ tên Giáo viên hướng dẫn]`
- **Cơ sở giáo dục phổ thông:** `[Điền tên trường THPT]` *(Lưu ý: Tệp 1 `HO SO 1.pdf` có ghi tên trường/tên học sinh theo mẫu Phụ lục 6; tuyệt đối KHÔNG đưa tên trường/tên học sinh vào Tệp 2 `HO SO 2.pdf` và `POSTER.pdf`)*
- **Đơn vị dự thi:** `[Điền tên đơn vị dự thi]`
- **Thời gian thực hiện:** Từ ngày `20/10/2026` đến ngày `05/12/2026` *(kết thúc nghiên cứu trước hạn nộp hồ sơ dự thi tối thiểu 02 ngày theo quy định)*

---

## II. NHẬT KÝ THỰC HIỆN

| TT | Ngày | Nội dung công việc | Địa điểm thực hiện | Người thực hiện | Minh chứng | Kết quả | Xác nhận của GVHD *(>= 1 lần/tháng)* |
| :---: | --- | --- | --- | --- | --- | --- | :---: |
| 1 | 20/10/2026 | Xác định đề tài, câu hỏi nghiên cứu, 6 tiêu chí kỹ thuật & lập kế hoạch nghiên cứu MindClock | Trường / Tại nhà | Nguyễn Duy Quang, Nguyễn Minh Hoàng Long | Bản kế hoạch nghiên cứu & tiêu chí | Hoàn thành; thông qua định hướng ban đầu | *Ký xác nhận Tháng 10/2026* |
| 2 | 21/10/2026 – 23/10/2026 | Thiết kế kiến trúc hệ thống (Flutter, Kotlin, FastAPI, PostgreSQL) & đặc tả PRD | Tại nhà | Nguyễn Duy Quang | Bộ tài liệu kỹ thuật `docs/01-product/`, `docs/02-engineering/` | Hoàn thành kiến trúc tách lớp cục bộ & máy chủ | |
| 3 | 24/10/2026 – 25/10/2026 | Thiết kế giao diện nguyên mẫu UI/UX trên Figma & bộ tài nguyên trực quan | Trường / Tại nhà | Nguyễn Minh Hoàng Long | Nguyên mẫu Figma & bộ ảnh tài nguyên `app/assets/` | Hoàn thành bộ khung màn hình chính | |
| 4 | 26/10/2026 – 02/11/2026 | Phát triển lõi ứng dụng Android Flutter, `AlarmManager` & dịch vụ dừng khẩn cấp ngoại tuyến | Phòng Lab / Tại nhà | Nguyễn Duy Quang | Mã nguồn `app/`, `AlarmRingService.kt` (`12/12` test Kotlin đạt) | Chuông & dừng khẩn cấp chạy cục bộ ổn định | |
| 5 | 03/11/2026 – 10/11/2026 | Xây dựng máy chủ FastAPI, SQLAlchemy, Alembic & cơ sở dữ liệu PostgreSQL | Phòng Lab / Tại nhà | Nguyễn Duy Quang | Mã nguồn `services/api/`, migration scripts | Hoàn thành API xác thực, lịch học & tính điểm | |
| 6 | 11/11/2026 – 13/11/2026 | Thu thập, thống kê & trích xuất chỉ mục khuôn mẫu từ bộ dữ liệu `VNHSGE` (`17.054` mục / 9 môn) | Phòng Lab / Tại nhà | Nguyễn Duy Quang, Nguyễn Minh Hoàng Long | `data/sources/registry.json`, `vnhsge_blueprint_index.json` | Chỉ mục `406` tệp (`13.627` train / `1.730` eval / `1.697` test), `0%` nguyên văn | |
| 7 | 14/11/2026 – 15/11/2026 | Tinh chỉnh Prompt Engineering sư phạm & cấu trúc phản hồi Socratic cho AI MindClock | Phòng Lab / Tại nhà | Nguyễn Duy Quang, Nguyễn Minh Hoàng Long | Cấu hình prompt AI & bảng tiêu chí đánh giá | Giảm rò đáp án sớm, tăng độ bám chuẩn chương trình | |
| 8 | 16/11/2026 – 21/11/2026 | Khảo sát nhu cầu `202` phiếu THPT; chạy benchmark `28` lượt đánh giá AI & kiểm thử tích hợp | Trường / Phòng Lab | Nguyễn Minh Hoàng Long, Nguyễn Duy Quang | Bảng tính khảo sát (`202` phiếu), biểu đồ `fig_01`, `fig_02` | Đạt `4,89–5,00/5,00` điểm sư phạm AI; `202` phiếu hợp lệ | *Ký xác nhận Tháng 11/2026* |
| 9 | 22/11/2026 – 04/12/2026 | Xây dựng không gian học 2D Godot 4.3, chuẩn đề 3 phần QĐ 764 (`T135–T139`), sân Boss 16-bit & chống lặp 100% | Phòng Lab / Tại nhà | Nguyễn Duy Quang, Nguyễn Minh Hoàng Long | `game_godot/`, ảnh chụp OpenGL `t135–t139` | Hoàn thiện luồng giải đề 3 phần, bảng chữa đề & Co-op | |
| 10 | 05/12/2026 | Nối sống Gemini 3 Flash qua cầu HTTP native miễn nhiễm CORS (`T140`), tách **Phòng Solo 2 chế độ** (`25p/5p` vs `45–90p`), kiểm thử toàn hệ thống & đóng gói APK `85,4 MB` | Phòng Lab / Tại nhà | Nguyễn Duy Quang, Nguyễn Minh Hoàng Long | `pytest` (`28/28`), `flutter test` (`6/6`), Docker live check, ảnh `t140_01–06` | Hệ thống đạt `100%` ca kiểm thử tự động & chạy thật trên Docker | *Ký xác nhận Tháng 12/2026* |

---

## III. KÊ KHAI CÔNG VIỆC

### 1. Nguyễn Duy Quang (Trưởng nhóm)
| Nội dung công việc | Chi tiết công việc | Minh chứng |
| --- | --- | --- |
| Thiết kế kiến trúc & Lập trình lõi hệ thống | Thiết kế kiến trúc phân lớp Flutter/Kotlin, FastAPI/PostgreSQL, tích hợp Firebase Auth & cầu nối HTTP native Android vượt CORS WebView. | Mã nguồn `app/`, `services/api/`, `GodotCafePlatformView.kt` |
| Phát triển Engine AI & Không gian 2D Godot 4.3 | Lập trình luồng sinh đề song song QĐ 764 qua Gemini API, chỉ mục khuôn mẫu `VNHSGE`, phòng Solo 2 chế độ và sân Boss 16-bit. | `question_generator.py`, `vnhsge_dynamic_backup.py`, `game_godot/` |
| Kiểm thử tự động & Đóng gói | Chạy kiểm thử `pytest` (`28` ca), `flutter test` (`6` bộ), Gradle Kotlin, Docker Compose và đóng gói APK phát hành (`85,4 MB`). | Logs kiểm thử `tasks/T140*/tests.md` |

### 2. Nguyễn Minh Hoàng Long (Thành viên)
| Nội dung công việc | Chi tiết công việc | Minh chứng |
| --- | --- | --- |
| Khảo sát nhu cầu & Thống kê số liệu | Thu thập, rà soát chất lượng dữ liệu `202` phiếu khảo sát học sinh THPT (`100` lớp 12, `99` lớp 10–11, `3` THCS) và tổng hợp biểu đồ. | Tệp dữ liệu khảo sát (`202` phiếu), `fig_01_survey_202.png` |
| Thiết kế UI/UX & Prompt Sư phạm AI | Thiết kế luồng giao diện Figma, xây dựng prompt sư phạm (`SKILL.md`), tổng hợp và chấm điểm benchmark `28` lượt đánh giá AI. | Bảng benchmark `28` lượt, `fig_02_ai_benchmark_28turns.png` |
| Hoàn thiện báo cáo & Nhật ký nghiên cứu | Biên tập thuyết minh, đối chiếu quy cách hồ sơ dự thi và tổng hợp minh chứng hình ảnh, số liệu. | Báo cáo KHKT & Nhật ký nghiên cứu |

### 3. Người hướng dẫn nghiên cứu 1
| Họ và tên | Đơn vị | Email | Điện thoại |
| --- | --- | --- | --- |
| `[Điền họ tên GVHD]` | `[Trường THPT]` | `[Email GVHD]` | `[SĐT GVHD]` |
| **Mối quan hệ với học sinh** | **Chuyên môn được đào tạo** | **Những công việc đã làm để hỗ trợ học sinh** | **Thời gian hỗ trợ** |
| Giáo viên hướng dẫn | `[Tin học / Chuyên môn phù hợp]` | Hướng dẫn phương pháp nghiên cứu khoa học, rà soát tính liêm chính khoa học, kiểm tra định kỳ nhật ký nghiên cứu và góp ý kiểm chứng dữ liệu. | `20/10/2026 – 05/12/2026` |

### 7. Hỗ trợ có trả phí
- Học sinh và/hoặc phụ huynh có phải trả chi phí cho sự hỗ trợ nào không? **Không [X]** *(Nhóm tự nghiên cứu, sử dụng hạ tầng máy tính cá nhân và hạn mức API phục vụ thử nghiệm kỹ thuật).*

---

## IV. DỮ LIỆU NGHIÊN CỨU

1. Bộ dữ liệu khảo sát nhu cầu học sinh THPT (`202` phiếu hợp lệ, thu thập `20/11/2026 – 21/11/2026`).
2. Bộ dữ liệu đánh giá chất lượng sư phạm AI MindClock (`28` lượt chuẩn hóa, `4` cấu hình đối chứng).
3. Chỉ mục khuôn mẫu cấu trúc chương trình GDPT 2018 trích xuất từ `406` tệp (`17.054` mục) `VNHSGE` (`vnhsge_blueprint_index.json`).
4. Nhật ký kiểm thử tự động (`pytest` `28/28`, `flutter test` `6/6`, Gradle `:app:testDebugUnitTest`, Godot Headless `GODOT_HEADLESS_TEST_PASS`) và bộ `16` hình ảnh/biểu đồ minh chứng thực tế (`docs/competition/images/`).

---

## V. KÊ KHAI HỒ SƠ

- [ ] 1) Ý kiến bằng văn bản của người có chuyên môn phù hợp về yếu tố rủi ro *(Dự án phần mềm giáo dục thuộc mức an toàn để thực hiện)*.
- [ ] 2) Phiếu đồng ý cung cấp thông tin/tham gia nghiên cứu (`IVd`) *(Áp dụng nếu mở rộng phỏng vấn/thu thập dữ liệu cá nhân trực tiếp)*.
- [ ] 3) Thí nghiệm ngoài nhà trường tại phòng thí nghiệm chuyên ngành (`IVc`) *(Không áp dụng)*.
- **4) Kê khai sử dụng công nghệ số, trí tuệ nhân tạo:**
  - [ ] a) Chỉ tra cứu thông tin, kiểm tra chính tả.
  - **[X] b) Được phép sử dụng nhưng phải khai báo theo quy định** *(Chi tiết tại Phụ lục 7 bên dưới)*.

---
---

# PHIẾU KHAI BÁO SỬ DỤNG CÔNG NGHỆ SỐ, TRÍ TUỆ NHÂN TẠO (PHỤ LỤC 7)

## I. THÔNG TIN CHUNG
- **Tên dự án dự thi:** MindClock — Hệ thống báo thức thông minh kết hợp ôn tập chủ động và không gian tự học cho học sinh trung học phổ thông
- **Lĩnh vực dự thi:** Công nghệ thông tin
- **Học sinh/Trưởng nhóm:** Nguyễn Duy Quang · **Thành viên:** Nguyễn Minh Hoàng Long
- **Người hướng dẫn nghiên cứu:** `[Điền họ tên GVHD]` · **Cơ sở giáo dục:** `[Điền tên trường THPT]`

## II. KÊ KHAI SỬ DỤNG CÔNG NGHỆ SỐ, TRÍ TUỆ NHÂN TẠO

### 1. Công cụ sử dụng
| TT | Tên công cụ công nghệ số, AI | Mục đích sử dụng; nội dung sử dụng | Mức độ sử dụng | Ghi chú |
| :---: | --- | --- | --- | --- |
| 1 | **Google Gemini API** (`gemini-3-flash-preview`, `gemini-3.5-flash-lite`, `gemini-flash-lite-latest`) | Tích hợp vào backend của sản phẩm MindClock để: (a) trích xuất ảnh thời khóa biểu thành bản nháp; (b) sinh câu hỏi luyện tập 3 phần QĐ 764 dựa trên khuôn mẫu cấu trúc; (c) đóng vai Cố vấn AI gợi mở lỗi sai theo phương pháp Socratic. | Thành phần tính năng cốt lõi trong sản phẩm, có bộ kiểm tra toán học & fallback ngoại tuyến kiểm soát | Không lưu ảnh học sinh; không tự cấp điểm xếp hạng |
| 2 | **Antigravity AI Coding Agents** | Hỗ trợ gợi ý khung mã nguồn thử nghiệm, rà soát lỗi cú pháp (Flutter/Kotlin/FastAPI/GDScript), sinh kịch bản kiểm thử đơn vị và chuẩn hóa định dạng tài liệu kỹ thuật. | Công cụ hỗ trợ lập trình & kiểm thử dưới sự kiểm soát, sửa đổi và chạy kiểm chứng trực tiếp của học sinh | Học sinh trực tiếp thiết kế kiến trúc, gỡ lỗi và nghiệm thu |
| 3 | **Figma & Godot Engine 4.3** | Thiết kế giao diện nguyên mẫu UI/UX và biên tập không gian tự học 2D (`MindClock Cafe`). | Công cụ thiết kế & phát triển phần mềm | Tự cấu hình bố cục & logic |

### 2. Minh chứng sử dụng trí tuệ nhân tạo (Tóm tắt Nhật ký câu lệnh — Prompt Log đã xóa thông tin nhận dạng cá nhân)

**Tên công cụ:** Google Gemini API (Prompt vận hành trong hệ thống MindClock)  
**Tóm tắt các câu lệnh tiêu biểu và cơ chế kiểm soát đầu ra:**
1. **Nhóm câu lệnh sinh đề chuẩn QĐ 764 (`question_generator.py`):**
   - *Câu lệnh tóm tắt:* *"Đóng vai chuyên gia biên soạn đề THPT theo QĐ 764/QĐ-BGDĐT cho môn `[Môn]`, khối `[10/11/12]`, chuyên đề `[Chuyên đề tuần hiện tại]`, mức độ `[Nhận biết/Thông hiểu/Vận dụng]`. Dựa trên khung cấu trúc tham khảo (tuyệt đối không sao chép nguyên văn câu cũ), hãy sinh 1 câu hỏi gắn bối cảnh thực tế kèm đáp án đúng, phân tích lỗi sai từng phương án nhiễu và lời giải 3 bước ở định dạng JSON."*
   - *Phản hồi & Kiểm soát:* Hệ thống nhận JSON, kiểm tra tính hợp lệ cấu trúc QĐ 764 (`validate_qd764_question_payload`), kiểm tra độ khó (`validate_anti_triviality`), trộn ngẫu nhiên thứ tự phương án `A/B/C/D`, đối chiếu chống trùng lịch sử (`SHA-256`) trước khi hiển thị cho người học.
2. **Nhóm câu lệnh Cố vấn AI gợi mở Socratic (`gemini_service.py`):**
   - *Câu lệnh tóm tắt:* *"Bạn là Cố vấn môn `[Môn]` trong MindClock Cafe. Học sinh lớp `[Khối]` hỏi: `[Câu hỏi]`. Hãy trả lời ngắn gọn bằng tiếng Việt (tối đa 3–4 câu), chỉ ra chỗ dễ nhầm lẫn cốt lõi và gợi mở bước tiếp theo, không làm thay toàn bộ bài khi học sinh chưa thử."*
   - *Phản hồi & Kiểm soát:* AI trả lời câu gợi mở ngắn gọn, có kiểm tra định lượng trên benchmark 28 lượt đạt `100%` đúng chuyên môn và `4,89/5,00` điểm chất lượng sư phạm.
3. **Nhóm câu lệnh hỗ trợ lập trình & kiểm thử (`Antigravity AI Agents`):**
   - *Câu lệnh tóm tắt:* Yêu cầu viết test case `pytest`/`flutter test` kiểm tra cầu nối HTTP native Android vượt CORS WebView, kiểm tra tách biệt Phòng Solo (`0` peer) với Sảnh Quán, và tạo script vẽ biểu đồ thống kê từ số liệu khảo sát 202 phiếu & benchmark 28 lượt. Toàn bộ mã nguồn và kết quả kiểm thử được học sinh trực tiếp chạy, kiểm tra và xác nhận.

---
*………, ngày …… tháng 12 năm 2026*  
**Người hướng dẫn nghiên cứu** *(Ký, ghi rõ họ tên)* | **Học sinh/Trưởng nhóm** *(Ký, ghi rõ họ tên)* | **Thành viên** *(Ký, ghi rõ họ tên)*
