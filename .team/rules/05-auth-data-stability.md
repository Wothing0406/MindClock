# Rule 05 — Đăng nhập thật, dữ liệu bền vững, cache phòng & case biên

## 1. Hợp đồng xác thực thống nhất (Web App, Flutter Android & Godot Client)
Toàn bộ client dùng chung một luồng auth thật kết nối DB:
- `POST /api/auth/register` (hoặc route tương ứng `/api/v1/auth/register` — validate định dạng email/username, độ dài mật khẩu, báo lỗi rõ nếu trùng)
- `POST /api/auth/login` (so khớp mật khẩu băm an toàn `scrypt`/`argon2`/`bcrypt`)
- `POST /api/auth/refresh` (tự động gia hạn phiên khi access token hết hạn)
- `POST /api/auth/logout` (thu hồi refresh token, xóa sạch trạng thái phiên client)
- `GET /api/auth/me` (trả hồ sơ, khối lớp 10/11/12, tiến độ đang lưu DB)

**Yêu cầu vận hành:**
- Web dùng HTTP-only cookie hoặc cơ chế lưu token an toàn kèm interceptor xử lý `401` -> tự refresh đúng 1 lần trước khi mời đăng nhập lại.
- Godot lưu token cục bộ ở `user://` và đồng bộ cùng hồ sơ thật.
- Tải lại trang (F5), khởi động lại server hoặc đổi thiết bị không làm mất tài khoản, điểm thích nghi, lịch sử làm bài hay trạng thái NPC.
- Giữ ổn định WebSocket realtime (heartbeat `ping` định kỳ, tự nạp token mới khi reconnect).

## 2. Quản lý phòng học nhóm & dọn cache
- Kiểm soát rõ vòng đời `create -> join -> heartbeat -> leave -> cleanup` cho phòng học Solo/Nhóm.
- Có cơ chế dọn cache/phòng rỗng hoặc phiên hết hạn để tránh rò rỉ bộ nhớ, nhân đôi người dùng ma hoặc giữ dữ liệu cũ sang phiên sau.

## 3. Checklist phân tích case biên bắt buộc trước khi code
Trước mỗi thay đổi, ghi ngắn gọn 4 mục:
1. **Luồng dữ liệu:** Dữ liệu đi từ đâu -> qua hàm nào -> lưu bảng DB nào -> hiển thị ở đâu.
2. **Trạng thái:** Loading / Empty / Error / Offline / Hết phiên.
3. **Trường hợp biên:** Mất mạng giữa chừng, user bấm đúp nút gửi, AI trả sai JSON hoặc hết quota, ảnh 404, 2 sự kiện NPC nổ cùng 1 giây, học sinh chuyển khối/năm học.
4. **Kế hoạch kiểm chứng:** Lệnh/script/ảnh nào chứng minh thay đổi chạy đúng.
