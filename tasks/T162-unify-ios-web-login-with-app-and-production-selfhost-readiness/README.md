# T162 — Đồng Bộ Luồng Đăng Nhập / Đăng Ký Web iOS Khớp 100% Với App Android & Khóa Chặt Bộ Cấu Hình Docker Self-Host Production Sẵn Sàng Cho Máy Chủ Mới

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Đồng bộ luồng Login & Tạo tài khoản trên Web iOS khớp với App Android (`AuthScreen.tsx`, `apiClient.ts`, `services/ios_web_api`):**
     - Bổ sung ô **Nhập lại mật khẩu**, nút **Hiện / Ẩn mật khẩu**, kiểm tra đuôi email thật (chặn gõ nhầm `gmai.com` → gợi ý `gmail.com`, chặn email rác 10 phút giống `RealEmailValidator` & `local_auth.py` của App), chọn **Môn học ôn tập** ngay khi đăng ký (lưu thẳng vào `users.selected_subjects_json`) và tích xác nhận **Học sinh THPT / Quy tắc học tập**.
     - Bổ sung cầu nối xác thực dự phòng qua `FIREBASE_WEB_API_KEY` trong `services/ios_web_api/app/services/auth_service.py`: tài khoản từng tạo qua Firebase Auth trên App Android khi đăng nhập lần đầu trên Web iOS sẽ được xác thực và tự liên kết về đúng hồ sơ `User` (`auth_subject`) trên PostgreSQL.
     - Bổ sung `GET /api/v1/auth/providers` và `POST /api/v1/auth/google` trên `ios_web_api` để hỗ trợ đăng nhập Google đồng bộ với App Android khi cấu hình `GOOGLE_OAUTH_CLIENT_ID`.
  2. **Khóa chặt bộ Hosting Production cho máy tính/máy chủ mới (`deploy/selfhost/docker-compose.selfhost.yml`, `deploy/selfhost/.env.selfhost.example`, `services/api/docker-compose.yml`, `scripts/check_hosting_readiness.py`):**
     - Nâng cấp `deploy/selfhost/docker-compose.selfhost.yml` (vốn trước đó thiếu `ios-web-api` và `ios-pwa`) thành bộ Full-Stack Production hoàn chỉnh gồm `postgres`, `redis`, `api` (tự chạy `alembic upgrade head`), `ios-web-api` (`depends_on: api: service_healthy` chống lỗi thiếu bảng ở lần khởi chạy đầu tiên), `ios-pwa` (Nginx non-root gom toàn bộ Web + Godot 4.3 + `/api/` + `/ws/` + `/v1/` + `/download/*`) và profile `tunnel` / `temp-tunnel`.
     - Bổ sung `.env.selfhost.example` chuẩn hóa biến bảo mật (`POSTGRES_PASSWORD`, `LOCAL_AUTH_JWT_SECRET` bắt buộc khớp giữa `api` và `ios-web-api`, `GEMINI_API_KEY`, `IOS_WEB_PUBLIC_URL`, `FIREBASE_WEB_API_KEY`, `GOOGLE_OAUTH_CLIENT_ID`, `CLOUDFLARED_TUNNEL_TOKEN`) và script `scripts/check_hosting_readiness.py` tự kiểm tra toàn diện trước khi mở máy chủ thật.
- **Nguồn yêu cầu:** Yêu cầu trực tiếp của người dùng ngày `2026-12-09` ("ở web cho ios đã có luồng login giống app mọi thứ đã sẵn sàng đẻ hosting chưa").
- **Liên quan:** `T153`, `T160`, `T161`.

## Cổng trước coding

- [x] Đã rà soát đối chiếu `auth_screen.dart`, `firebase_auth_gateway.dart`, `services/api/app/routes/auth.py`, `AuthScreen.tsx`, `services/ios_web_api/app/services/auth_service.py`, `services/api/docker-compose.yml` và `deploy/selfhost/docker-compose.selfhost.yml`.
- [x] Đã phân tích Luồng dữ liệu thật, 4 trạng thái UI và Điểm mù/Rủi ro khi tự host trên máy mới.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả thực tế, ngày/môi trường.
- [x] Docs chuẩn (`docs/00-start/01-hien-trang.md`) cập nhật & `check_task_records.py` PASS.
- [x] `handoff.md` ghi SHA đã push lên `origin/main`.
