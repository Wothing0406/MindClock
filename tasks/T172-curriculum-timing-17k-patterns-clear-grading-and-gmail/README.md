# T172 — Chuẩn hóa tiến độ năm học, kích hoạt tri thức kho 17.054 câu, làm rõ cơ chế chấm & lời giải từng dòng, dọn dead code và cấu hình Gmail

- **Trạng thái:** `done`
- **Owner:** AI Agent
- **Created:** 2026-12-10
- **Roadmap Slice:** R1 / Curriculum Timing, Distilled 17k Blueprint Patterns, Clear Grading UX, Multi-line Concise Explanations & Gmail Auth

## Mục tiêu
1. **Đúng kiến thức theo thời điểm học (`pacingMode`: Theo tuần hiện tại / Học kì 1 / Học kì 2 / Tổng ôn cả năm):**
   - Đóng gói `curriculum_catalog_service.py` trực tiếp trong `services/api/app/services/` (không phụ thuộc `scripts/` khi chạy Docker), bao phủ 10 môn × Lớp 10, 11, 12 chia rõ chương Học kì 1 (`W1..18`) và Học kì 2 (`W19..35`).
   - Kết nối trực tiếp với `SubjectMemory` của học sinh và cho phép chọn nhanh phạm vi tiến độ ngay khi tạo đề; chặn tuyệt đối bài Học kì 2 lọt vào Học kì 1 và chặn bài Lớp 12 lọt vào Lớp 10/11.
2. **Phát huy tác dụng thực tế của kho 17.054 câu (`vnhsge_distilled_patterns.json`):**
   - Chưng cất khung dạng bài, từ khóa khái niệm, tỉ trọng đã hiệu chỉnh (sửa lỗi dồn `rules[0]` và lỗi `" dan_xuat_hydrocarbon"`) từ 406 đề nghiên cứu (không lưu văn bản đề gốc có bản quyền), tự động nạp vào `vnhsge_templates` khi server khởi động và bơm vào prompt sinh đề cho cả 3 phần (Phần I, II, III).
3. **Lời giải ngắn gọn, tách rõ từng dòng & Cơ chế chấm bài nhất quán (Web + Android):**
   - Sửa triệt để lỗi gộp 1 dòng do `\s` nuốt `\n` ở sanitizer, `mathChemFormatter.ts`, `apiClient.ts` và `math_formula_text.dart`; hiển thị từng bước `Bước 1`, `Bước 2`, `Bước 3` và từng mệnh đề `a, b, c, d` thành dòng riêng thoáng mắt, thu gọn lời giải súc tích.
   - Đồng nhất 2 chế độ: **Luyện từng câu** có nút chính **Chấm câu này** ngay dưới câu hỏi (lưu điểm ngay, giữ nháp khi chuyển câu) vs **Phòng thi bấm giờ** tự lưu nháp tự do, không khóa câu/không lộ đáp án giữa giờ, chấm toàn bài khi bấm **Nộp bài**.
4. **Dọn sạch Dead Code & Hoàn thiện luồng Gmail / Google Auth:**
   - Cắt bỏ hàm chết `_synthesize_unique_parameterized_item`, tách `diagram_spec_service.py`, gộp vòng lặp fallback trùng trong `question_generator.py`, và xóa khối Inline Exam trùng lặp (~400 dòng) trong `AiPracticeAndTutorScreen.tsx`.
   - Chuẩn hóa gửi mã Gmail (`587 STARTTLS` & `465 SSL`, tự bỏ khoảng trắng mật khẩu ứng dụng 16 ký tự), sửa lỗi nuốt thông báo lỗi Quên mật khẩu trên Android và cung cấp công cụ + hướng dẫn kích hoạt Gmail từng bước.
