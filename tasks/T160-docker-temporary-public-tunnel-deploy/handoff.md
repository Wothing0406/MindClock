# Bàn giao nhiệm vụ — T160

- **Trạng thái cuối:** `done`
- **Các thay đổi chính:**
  1. **Container `temp-tunnel` trong Docker (`services/api/docker-compose.yml`, `scripts/get_temp_docker_url.py`):** Chạy `cloudflare/cloudflared:latest` ở chế độ Quick Tunnel (`--url http://ios-pwa:8080`) cấp phát link HTTPS công khai tạm thời trực tiếp từ Docker, kèm script `get_temp_docker_url.py` tra cứu và kiểm tra 1 lệnh.
  2. **Reverse-proxy một đầu mối duy nhất (`apps/ios-pwa/nginx.conf`):** Gom đủ `/`, `/sw.js`, `/godot-cafe/`, `/api/`, `/ws/`, `/v1/`, `/health`, `/download` và `/download/mindclock-android.apk` qua cùng 1 link tạm, bảo toàn `X-Forwarded-Proto` & `X-Forwarded-Host`.
  3. **Dynamic Origin & CORS cho link tạm (`services/ios_web_api/app/main.py`, `routers.py`, `alarm_group_service.py`, `tests/test_t153_ios_web_bff.py`):** Tự suy `public_base_url` theo domain link tạm đang mở để Phím tắt iPhone và file `.ics` luôn gọi ngược đúng link tạm (và tự chuyển sang domain thật khi lên máy chủ riêng mà không cần sửa code).
- **Bằng chứng kiểm thử (`2026-12-08`, Windows 11 Docker):**
  - `pytest services/ios_web_api/tests -q`: `4 passed`.
  - `python scripts/get_temp_docker_url.py --verify`: `TEMP_DOCKER_URL=https://corpus-suddenly-cons-patrol.trycloudflare.com` (`5/5` endpoint `/`, `/sw.js`, `/godot-cafe/index.html`, `/api/v1/health`, `/download/mindclock-android.apk` đều trả `200`).
- **Rủi ro / Lưu ý vận hành:** Link Quick Tunnel (`*.trycloudflare.com`) sẽ đổi sang chuỗi ngẫu nhiên mới nếu container `api-temp-tunnel-1` bị tạo lại hoặc tắt máy hiện tại; chạy `python scripts/get_temp_docker_url.py` để lấy ngay link mới. Khi máy chủ vật lý của bạn về, chỉ cần chạy cùng bộ `docker compose` và gắn domain cố định vào biến `IOS_WEB_PUBLIC_URL`.
- **Git / GitHub sync:** Đã push lên nhánh `origin/main` tại commit `7071ef1` (`feat(T160): deploy full web PWA, Godot 4.3 game, API & APK via temporary Docker public tunnel`).
- **Điểm tiếp tục chính xác:** Sử dụng link tạm Docker hiện hành để test trên điện thoại hoặc chuyển sang máy chủ riêng khi máy tính mới về.
