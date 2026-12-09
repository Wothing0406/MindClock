# Spec — T172

## Acceptance Criteria
- **AC1 (Tiến độ năm học & Khái quát chương trình):** Học sinh Lớp 10/11/12 tạo đề ở `Học kì 1` hoặc `Theo tuần hiện tại` (khi đang ở HK1) tuyệt đối không bị lọt chương `Học kì 2` (như Nguyên hàm – Tích phân, Xác suất Bayes, Vật lí hạt nhân, Điện hóa) và không bị gán nhầm `slotDirectiveVi` Toán 12 cho các môn/khối khác; khi chưa cài đặt chương cụ thể, hệ thống tự tính tuần học từ `05/09` và lấy mẫu bao quát toàn bộ các chương đã học tới `tuần hiện tại + 2`.
- **AC2 (Tri thức 17.054 câu):** `services/api/app/data/vnhsge_distilled_patterns.json` được chưng cất từ kho 17.054 câu (chỉ giữ cấu trúc dạng bài, khái niệm và bẫy sai, không chứa câu chữ đề gốc) và tự động seed vào `vnhsge_templates` khi khởi động để Gemini & bộ sinh câu hỏi tham chiếu thật cho cả Phần I, II, III.
- **AC3 (Cơ chế chấm rõ ràng & Lời giải tách từng dòng ngắn gọn):**
  - Chế độ *Luyện từng câu*: có nút rõ **Chấm câu này** ngay dưới câu hỏi cho cả 3 phần (chưa đủ 4 ý Đúng/Sai hiện `Chọn đủ 4 ý (X/4)`), lưu nháp khi chuyển câu không mất dữ liệu.
  - Chế độ *Phòng thi bấm giờ*: tự lưu nháp, cho phép đổi đáp án tự do tới lúc bấm **Nộp bài** (không khóa câu và không lộ đáp án giữa giờ kể cả offline).
  - Lời giải tách rõ từng dòng (`Bước 1`, `Bước 2`, `Bước 3` và từng ý `a, b, c, d`), không bị gộp thành 1 dòng văn xuôi dài.
- **AC4 (Dọn Dead Code & Cấu hình Gmail):** Xóa dead code ở `question_generator.py` và khối Inline Exam trùng lặp ở `AiPracticeAndTutorScreen.tsx`; chuẩn hóa SMTP Gmail (`587`/`465`, bỏ dấu cách App Password), sửa hiển thị lỗi Quên mật khẩu trên Android và kèm script cấu hình nhanh cho VPS.
