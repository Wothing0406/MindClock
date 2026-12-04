# Nhật ký làm việc — T133

## 04/12/2026 — Khởi tạo & Hoàn thiện `T133` (Góp ý Cô giáo + UX Tinh Gọn + Engine Đề Sáng Hybrid Tăng Dần Độ Khó)

1. **Phân tích vấn đề & quy tắc bản quyền nguồn đề (`AGENTS.md §3`, `data/sources/registry.json`):**
   - `VNHSGE` và `VMLU` đang ở trạng thái `local_structure_and_quality_research_only_until_rights_review` (không sao chép nguyên văn đề bên thứ ba chưa duyệt bản quyền vào app).
   - Thiết kế **`morning_deck_service.py`**: kết hợp **Khung Archetype chuyên đề THPT do đội biên soạn** + **Exact Python Solver** tính chính xác 100% đáp án và 3 phương án nhiễu bám sát lỗi sai học sinh hay mắc (quên đổi `°C -> K`, quên đổi `cm² -> m²` & góc pháp tuyến Faraday, bẫy este phenol `1:2` NaOH, xác suất toàn phần Bayes, tích phân đổi dấu vận tốc, đảo ngữ `Hardly` / câu điều kiện `Had it not been for`, phiên mã bổ sung mARN).
   - Bổ sung tính năng **Chuẩn bị trước Bộ Đề Sáng (`1 alarm_primary + 3 practice`)**, khử trùng lặp bằng `SHA256 content_hash` lịch sử câu của user, cho phép Gemini trau chuốt lời dẫn nhưng **khóa cứng mọi con số/ký hiệu toán học** (`maybe_polish_stem_with_gemini`), và tự động nâng dần **4 bậc độ khó (`Bậc 1 Nhận biết -> Bậc 4 Vận dụng cao`)** theo chuỗi ngày & điểm thông thạo.
2. **Sổ tay Lỗi sai & Hồ sơ "Đã học được những gì" (Flutter + FastAPI):**
   - Bổ sung `POST /v1/learning/record-attempt` & `GET /v1/learning/summary` (xử lý đồng nhất naive/aware UTC datetime trên SQLite & PostgreSQL).
   - Xây dựng `LearningProgressLedger`, `DiagnosticQuestionBank`, `DiagnosticPracticeSheet` (`17–20sp`), thẻ `today-daily-diagnostic-card` ngay dưới Báo thức Sáng Chính (kèm nút `Sửa N lỗi sai ngay (+5 Xu)`) và bảng `me-learning-mastery-card` trên `MeGuestScreen`.
3. **Tinh gọn Game Cafe Godot 4.3 & Kiểm tra trực quan 2 vòng (`t133_01..04.png`):**
   - Nâng cỡ chữ toàn bộ HUD/nút/shop/hội thoại/quiz lên `17–26px`, gỡ bỏ 5 nút đồng hồ trùng lặp, thêm nút `Quầy Nước` 1 chạm trên thanh đầu màn.
   - Vòng 1 chụp `t133_02_focus_room_pixel_clock.png` phát hiện `z_index = 2` ở tỉ lệ `1.42x` che mặt nhân vật ngồi bàn; vòng 2 tinh chỉnh Đồng hồ Pixel (`0.84x`, `z_index = 1`) và ly nước (`0.38x`, `z_index = 1`) đặt gọn trên nửa trên mặt bàn gỗ còn học sinh ngồi phía trước (`z_index = 3`) — sắc nét, tự nhiên 100%, không đè chi tiết nào.
