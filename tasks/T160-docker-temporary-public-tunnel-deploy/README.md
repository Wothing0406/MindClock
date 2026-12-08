# T160 — Deploy Web App, Game Godot 4.3, API & Tải APK Qua Link Tạm Docker (`temp-tunnel`) Trong Lúc Chờ Máy Chủ Tự Host Thật Sự

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. Đóng gói và chạy container `temp-tunnel` (`cloudflare/cloudflared:latest` Quick Tunnel) trong `services/api/docker-compose.yml` trỏ thẳng tới `http://ios-pwa:8080`, cấp phát link HTTPS tạm thời (`https://*.trycloudflare.com`) chạy hoàn toàn từ Docker mà không phụ thuộc tên miền cố định.
  2. Cấu hình `apps/ios-pwa/nginx.conf` gom đủ một đầu mối duy nhất qua link tạm Docker: giao diện Web PWA (`/`), game Godot 4.3 WebGL2 (`/godot-cafe/`), iOS/Web API (`/api/`), Realtime WebSocket (`/ws/`), Core Backend API (`/v1/`) và đường dẫn tải APK Android (`/download`, `/download/mindclock-android.apk`), đồng thời giữ nguyên header `X-Forwarded-Proto` và `X-Forwarded-Host`.
  3. Cập nhật `services/ios_web_api` (`main.py`, `routers.py`, `alarm_group_service.py`) nhận diện động `public_base_url` từ `Request` hiện tại (`https://*.trycloudflare.com` hoặc domain thật về sau) và mở CORS cho `https://*.trycloudflare.com`, đảm bảo Phím tắt iPhone (`shortcutUrl`, `callback_url`, `automationWakeUrl`) và file lịch `.ics` luôn mở ngược về đúng link tạm đang dùng.
  4. Cung cấp script tiện ích `scripts/get_temp_docker_url.py` để lấy và kiểm tra tình trạng link tạm Docker bằng 1 lệnh mỗi khi khởi động lại container.
- **Nguồn yêu cầu:** Yêu cầu trực tiếp của người dùng ngày `2026-12-08` ("deploy vào link tạm docker đợi máy tính tôi về rồi bắt đầu hosting thật sự").
- **Liên quan:** `T153`, `T156`, `T159`.

## Cổng trước coding

- [x] Đã rà soát `services/api/docker-compose.yml`, `apps/ios-pwa/nginx.conf`, `services/ios_web_api/app/main.py`, `routers.py`, `alarm_group_service.py`.
- [x] Đã phân tích luồng dữ liệu, trạng thái mạng/cookie HTTPS và các điểm mù (CORS, Shortcut callback domain, WebSocket upgrade, link thay đổi khi container restart).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả thực tế, ngày/môi trường.
- [x] Docs chuẩn (`docs/00-start/01-hien-trang.md`) cập nhật & `check_task_records.py` PASS.
- [x] `handoff.md` ghi SHA đã push lên `origin/main`.
