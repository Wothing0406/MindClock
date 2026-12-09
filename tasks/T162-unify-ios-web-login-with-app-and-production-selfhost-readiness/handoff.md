# Bàn giao nhiệm vụ — T162

- **Trạng thái cuối:** `done`
- **Các thay đổi chính:**
  1. **Đồng bộ luồng Đăng nhập / Tạo tài khoản Web iOS với App Android (`AuthScreen.tsx`, `apiClient.ts`, `services/ios_web_api`):** Bổ sung Hiện/Ẩn mật khẩu, Nhập lại mật khẩu, thang độ mạnh mật khẩu trực quan, chặn email gõ nhầm đuôi (`gmai.com` → `gmail.com`) và mail rác 10 phút, chọn Môn ôn tập (`selectedSubjects` lưu thẳng vào PostgreSQL `users`), xác nhận THPT, đăng nhập Google (`/api/v1/auth/google`) và cầu nối dự phòng Firebase Auth (`FIREBASE_WEB_API_KEY`).
  2. **Bộ Full-Stack Docker Self-Host Production hoàn chỉnh (`deploy/selfhost/docker-compose.selfhost.yml`, `deploy/selfhost/.env.selfhost.example`, `services/api/docker-compose.yml`, `scripts/check_hosting_readiness.py`):** Đóng gói đủ 5 container `postgres`, `redis`, `api` (tự chạy `alembic upgrade head`), `ios-web-api` (`depends_on: api: service_healthy`), `ios-pwa` (1 cổng Nginx non-root gom toàn bộ Web + Godot + API + WebSocket + APK) và profile `tunnel` / `temp-tunnel`, loại bỏ đường dẫn cứng `${USERPROFILE}`.
- **Bằng chứng kiểm thử (`2026-12-09`, Windows 11):**
  - `pytest services/ios_web_api/tests -q`: `4 passed`.
  - `vitest run`: `5/5 passed` · `tsc -b && vite build`: sạch lỗi.
  - `python scripts/check_hosting_readiness.py`: `HOSTING_READINESS_OK` (3/3 Dockerfile multi-stage non-root, 16 Alembic migrations, Godot WebGL2 bundle, APK `90,774,926` bytes).
- **Rủi ro / Lưu ý vận hành:** Trên máy hiện tại sau lần reboot hệ thống, Docker Desktop chưa bật lại; khi muốn bật lại link tạm trên máy hiện tại chỉ cần mở Docker Desktop rồi chạy `docker compose -f services/api/docker-compose.yml up -d --build` + `python scripts/get_temp_docker_url.py --verify`. Khi máy tính mới về, copy `deploy/selfhost/.env.selfhost.example` thành `deploy/selfhost/.env`, điền `POSTGRES_PASSWORD` + `LOCAL_AUTH_JWT_SECRET` + `GEMINI_API_KEY` rồi chạy 1 lệnh `docker compose -f deploy/selfhost/docker-compose.selfhost.yml up -d --build`.
- **Git / GitHub sync:** Đã push lên nhánh `origin/main` tại commit `37b04fc` (`feat(T162): unify iOS Web auth flow with Android App and harden full-stack self-host Docker stack`).
- **Điểm tiếp tục chính xác:** Bê nguyên repo sang máy chủ mới và chạy `python scripts/check_hosting_readiness.py` trước khi `docker compose up -d --build`.
