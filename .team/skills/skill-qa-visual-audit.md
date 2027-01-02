# Skill — Kiểm tra giao diện & hành vi bằng "mắt thật"

## Khi nào dùng
Khi `QA_EYES` soi hiện trạng hoặc `BUILDER` chụp đối chiếu `after_*.png` sau khi sửa UI/API/Flutter/Godot.

## Các bước thực hiện
1. **Xác nhận tiến trình chạy thật:** Kiểm tra URL web app, FastAPI `/api/health` (hoặc `/health`) và DB. Nếu chưa bật hoặc thiếu env, dừng và đánh dấu `UNVERIFIED`.
2. **Chạy script kiểm tra Web (`scripts/verify_ui.py` với Playwright):**
   - Duyệt qua các route chính (`/`, `/login`, `/study`, `/boss`, `/room` hoặc route thật trong repo) ở 2 kích thước: `1280x800` (desktop) và `390x844` (mobile).
   - Ghi nhận: `console.error`, `pageerror`, response HTTP `>= 400`, thẻ `<img>` lỗi (`!complete || naturalWidth === 0`), nút/link nhỏ `< 36px`, `overflowX === true`, từ khóa kỹ thuật nghi lộ trên text DOM (đối chiếu ngữ cảnh để tránh báo nhầm đề Tin học/Tiếng Anh).
   - Lưu ảnh PNG `before_*` (lượt soi) hoặc `after_*` (lượt sau sửa) vào `.team/screenshots/`.
3. **Mở ảnh bằng mắt:** Xem trực tiếp từng file PNG để kiểm tra điều DOM khó đo: chữ dính lề, lệch card, màu chữ mờ khó đọc, bố cục đồng hồ lặp, cảm giác chật/rối trên mobile.
4. **Test luồng tương tác sống:** Tự click đăng ký -> sai mật khẩu -> đúng mật khẩu -> reload F5 -> mở 1 bài học -> mở Boss -> thoát phòng -> đăng xuất.
5. **Kiểm tra Godot client:**
   - Chạy kiểm tra headless parse/scene để bắt lỗi cú pháp GDScript và thiếu resource.
   - Nếu máy có màn hình hoặc `Xvfb`, chạy script tạm đợi vài frame rồi gọi `get_viewport().get_texture().get_image().save_png(...)` để mở ảnh kiểm tra quán học 2D; không có thì ghi rõ `UNVERIFIED (no display)`.

## Tiêu chí đạt
Mọi phát hiện đều gắn đường dẫn ảnh hoặc dòng log cụ thể; không còn lỗi `P0`/`P1` mở hoặc đã chuyển `needs_human` theo luật 2 vòng.
