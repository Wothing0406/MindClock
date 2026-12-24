# Bàn giao
- **Trạng thái:** `verifying` — đã chạy test mã và API local; chờ người dùng xác nhận giao diện thực tế.
- **Đã làm:** giữ dấu âm khi làm sạch; API phát hiện phương án rỗng/trùng sau xử lý, không dùng lại cache lỗi, trả 422 cho câu cũ không hợp lệ; Godot lọc phương án sau định dạng, tạm dừng boss nếu hết câu.
- **Test:** pytest T199/T151/T170 13 PASS; Godot kiểm T199 và NPC PASS; API local kiểm 12 môn và một câu Gemini; web export tạm exit 0, đã cập nhật bản local.
- **Giới hạn:** chưa kiểm tương tác trực tiếp trên browser; chưa giải bài toán tổng quát mọi biểu thức tương đương. `check_docs_links.py` có lỗi từ các tài liệu `.agents/skills/` sẵn có. Không bảo đảm không lặp chủ đề giữa các trận.
- **Điểm tiếp tục chính xác:** người dùng tải lại `http://127.0.0.1:8767/index.html` bằng Ctrl+F5, bắt đầu trận và kiểm dấu âm; sau đó xác minh UI, rà test/secret, đồng bộ Git theo quy trình.
- **Git:** đã xác minh commit `ca388d6bd9fa9b62a9916f6c5b12d1f140e20d04` trên `origin/Long`; không stage `.env`, DB hay key.