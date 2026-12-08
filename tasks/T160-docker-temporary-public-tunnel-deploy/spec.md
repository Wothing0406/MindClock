# Đặc tả nhiệm vụ — T160

## Tiêu chí nghiệm thu (Acceptance Criteria)

- **AC1 (Container `temp-tunnel` cấp link HTTPS công khai tự động từ Docker):** `services/api/docker-compose.yml` có service `temp-tunnel` xuất link `https://*.trycloudflare.com` trỏ vào `http://ios-pwa:8080`, hoạt động độc lập không cần cấu hình DNS/tên miền riêng.
- **AC2 (Một link tạm duy nhất phục vụ trọn bộ Web + Game + API + WebSocket + APK):** Truy cập qua link `https://*.trycloudflare.com` trả về `200 OK` cho Web PWA (`/`), Service Worker (`/sw.js`), Godot 4.3 Cafe (`/godot-cafe/index.html`), Health API (`/api/v1/health`, `/v1/health` hoặc `/health`) và tải APK (`/download/mindclock-release.apk`).
- **AC3 (Dynamic Origin cho iOS Shortcut & `.ics` trên link tạm):** `services/ios_web_api` tự suy ra `public_base_url` từ `X-Forwarded-Proto` + `Host` của request (hỗ trợ cả `*.trycloudflare.com` lẫn domain thật sau này) để `automationWakeUrl`, `shortcutUrl` callback và `.ics` trỏ đúng về link tạm đang mở; CORS chấp nhận `https://*.trycloudflare.com`.
- **AC4 (Script tra cứu link tạm 1 lệnh):** `python scripts/get_temp_docker_url.py` in ra link `https://*.trycloudflare.com` hiện hành từ log container `temp-tunnel` và kiểm tra phản hồi HTTP thực tế.
