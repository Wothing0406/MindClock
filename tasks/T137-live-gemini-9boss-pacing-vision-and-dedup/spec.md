# Đặc tả yêu cầu — T137

## 1. Mục tiêu
Khắc phục triệt để tình trạng câu hỏi tĩnh, lặp lại, kẹt ở chương đầu năm học và khóa cứng Boss Tiếng Anh bằng cách kích hoạt live Gemini API (sinh đề + chấm ảnh bài giải viết tay), mở khóa đủ hệ thống Boss 9+ môn THPT, đồng bộ tiến độ thực năm học `2026–2027` theo tỷ lệ `60% hiện tại / 40% ôn tập`, leo thang độ khó theo Level người chơi & Cấp Boss, và chống trùng lặp `100%` bằng hash/embedding trong Firestore.

## 2. Tiêu chí nghiệm thu (Acceptance Criteria)

- **AC-01 (Live Gemini API Sinh Đề & Chấm Điểm Động):**
  - Chuyển model mặc định sang `gemini-3-flash-preview` kèm chuỗi failover tự động (`gemini-3-flash-preview` → `gemini-3.5-flash-lite` → `gemini-flash-lite-latest`), bật `prefer_live_gemini=True` mặc định khi có `GEMINI_API_KEY`.
  - Kiểm chứng gọi thật Gemini API trả về câu hỏi mới (`aiGenerated = True` / `generationSource = "live_gemini"`) và chấm bài giải động.

- **AC-02 (Mở Khóa Đầy Đủ Hệ Thống Boss 9+ Môn Học THPT):**
  - Đầy đủ 9 môn yêu cầu (`Toán`, `Vật lí`, `Hóa học`, `Sinh học`, `Ngữ văn`, `Lịch sử`, `Địa lí`, `Tin học`, `Tiếng Anh` + `GDKT&PL`) đều có Boss riêng biệt (tên, kỹ năng, sprite riêng, trọng tài cố vấn riêng) trên Backend (`/v1/bosses/roster`, `/v1/bosses/encounter`), Godot 4.3 (`Sân Boss` với bộ chọn đủ 9 môn), Flutter (`SubjectCatalog`, `CafePlayableRoster`, `CafeGameCatalog`, `CafePlayableCanvas`) và Web (`portal.js`). Không còn khóa cứng hay dùng lại sprite `boss-ngu-phap` của Tiếng Anh cho môn khác.

- **AC-03 (Đồng Bộ Tiến Độ Thực Năm Học 2026–2027 & Tỷ Lệ 60% Hiện Tại + 40% Ôn Tập/Hay Sai):**
  - Tính tuần học tự động theo ngày thực tế năm học `2026–2027` (ví dụ `05/12/2026` = Tuần 14 Học kì I; Lớp 12 môn Toán cập nhật đúng chương `"Vectơ và hệ tọa độ trong không gian (Oxyz)"`, xóa bỏ trạng thái kẹt ở `"Tính đơn điệu của hàm số"` trên cả `subject_memory_service.py` và `morning_question_selector.dart`).
  - Bộ lập lịch chuyên đề `select_60_40_topic_plan` phân bổ đúng tỷ lệ **60% chuyên đề tuần hiện tại trên lớp + 40% chuyên đề cũ cần ôn tập ngắt quãng (Spaced Repetition) hoặc chuyên đề người dùng hay làm sai**.

- **AC-04 (Chuẩn QĐ 764, Mô Hình Hóa Thực Tế, Chấm Ảnh Viết Tay AI Vision & Anti-Triviality Theo Level):**
  - Đúng định dạng QĐ 764 (`MULTIPLE_CHOICE`, `TRUE_FALSE` 4 ý, `SHORT_ANSWER` kèm nút **Chụp ảnh bài giải viết tay để AI Vision chấm** trên `DiagnosticPracticeSheet` và endpoint `/v1/exams/grade-and-review`, giữ nguyên đường nhập chữ và không lưu ảnh bài làm mặc định).
  - Bắt buộc lồng ghép bối cảnh bài toán thực tế (đời sống, kỹ thuật, kinh tế).
  - Cơ chế leo thang độ khó theo `playerLevel` & `bossLevel`: ở level cao (`playerLevel >= 5` hoặc `bossLevel >= 4`), bắt buộc sinh câu Vận dụng – Vận dụng cao (`8,5–9,75+ điểm`) nhiều bước tư duy; bộ lọc `validate_anti_triviality` chặn câu nhận biết đơn giản 1 bước.

- **AC-05 (Chống Trùng Lặp 100% Qua Hash & Embedding Vector Trong Firestore `user_question_history`):**
  - Lưu lịch sử câu hỏi người dùng đã gặp vào Firestore collection `user_question_history` (khóa `allow read, write: if false;` ở client trong `firestore.rules`) gồm `exactHash`, `skeletonHash` và `embedding64` (vector 64 chiều chuẩn hóa L2).
  - Chặn `100%` câu trùng `exactHash`, trùng `skeletonHash` hoặc có độ tương đồng cosine `>= 0.92` với câu người dùng đã từng làm.
