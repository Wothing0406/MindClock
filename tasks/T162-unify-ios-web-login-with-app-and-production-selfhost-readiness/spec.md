# Đặc tả nhiệm vụ — T162

## Tiêu chí nghiệm thu (Acceptance Criteria)

- **AC1 (Luồng Đăng nhập / Đăng ký Web iOS đồng nhất với App Android):** `AuthScreen.tsx` có Hiện/Ẩn mật khẩu, Nhập lại mật khẩu, chọn Khối lớp (10/11/12) + chọn Môn học chính (`selectedSubjects`), xác nhận học sinh THPT, chặn email gõ nhầm đuôi/email rác 10 phút giống App Android và giữ nguyên tab nối nhanh `Mã 6 số` cho Safari iPhone; ngôn ngữ tự nhiên 100%.
- **AC2 (Liên thông tài khoản 2 chiều App Android ↔ Web iOS):** Tài khoản đăng ký qua PostgreSQL hoặc Firebase Auth (`FIREBASE_WEB_API_KEY`) hoặc Google (`GOOGLE_OAUTH_CLIENT_ID`) đều đăng nhập xuyên suốt trên cả `services/api` và `services/ios_web_api` với cùng `User`, ví Xu, nhóm học và lịch báo thức.
- **AC3 (Full-Stack Docker Self-Host Production hoàn chỉnh):** `deploy/selfhost/docker-compose.selfhost.yml` đóng gói trọn bộ `postgres`, `redis`, `api`, `ios-web-api` (đợi `api` chạy xong `alembic upgrade head`), `ios-pwa` và `tunnel`/`temp-tunnel` không còn đường dẫn cứng máy cục bộ Windows (`${USERPROFILE}`), kèm `.env.selfhost.example` và `scripts/check_hosting_readiness.py`.
