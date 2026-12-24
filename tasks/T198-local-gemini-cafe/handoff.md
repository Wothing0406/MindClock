# Bàn giao
- **Trạng thái:** `verifying` — Gemini thật đã phản hồi qua API local; chưa kiểm tương tác UI trên browser.
- **Đã làm:** API FastAPI và cầu nối chỉ bind 127.0.0.1; Quán học tại `http://127.0.0.1:8767/index.html`, API tại cổng 8000; `.env` giữ key trên máy, được gitignore, không có key trong mã.
- **Kiểm:** 6 kiểm thử cầu nối PASS; API cố vấn qua proxy `isFallback=false`, TTS `ok` có audio, một câu luyện tập `liveGeminiCount=1`. Các tài nguyên HTML/JS/WASM/PCK HTTP 200, PCK có chữ ký GDPC; SQLite migration lên 0021 PASS. Nhóm pytest NPC/T149 29 PASS, 1 FAIL ở kỳ vọng corpus `blueprint_fallback` so với `distilled_17k_blueprint`, ngoài phạm vi task.
- **Chưa kiểm:** Tương tác và âm thanh thực tế trên browser; Godot export đã ghi tệp nhưng tiến trình thoát mã lỗi khi đóng, chưa xác định nguyên nhân. Không hứa hết lặp câu: chưa triển khai lịch sử dạng bài giữa các trận.
- **Điểm tiếp tục chính xác:** người dùng mở bản local cổng 8767 và hỏi cố vấn/đấu boss; kiểm thời gian chờ, xử lý fallback và âm thanh thực; điều tra lỗi export nếu giao diện không tải. Khởi động lại API sau khi sửa `.env`; không in key.
- **Git:** đã xác minh commit `ca388d6bd9fa9b62a9916f6c5b12d1f140e20d04` trên `origin/Long`; `.env` và DB không được theo dõi. Không ghi key, lời giải cá nhân hoặc nội dung bài học sinh vào log/hồ sơ.
- Kiểm tài liệu: `check_task_records.py` PASS; `check_docs_links.py` FAIL do các liên kết được báo trong `.agents/skills/` có sẵn từ bản Git trước task.
