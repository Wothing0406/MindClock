# Nhật ký làm việc — T160

- `2026-12-08`: Khởi tạo hồ sơ `T160` để triển khai container `temp-tunnel` xuất link HTTPS tạm thời từ Docker phục vụ trọn bộ Web PWA, Godot 4.3 Cafe, API/WebSocket và tải APK trong lúc chờ máy chủ tự host thật sự.
- `2026-12-08`: Bổ sung `_resolve_public_base_url` trong `services/ios_web_api/app/routers.py`, `public_base_url` override trong `AlarmAndGroupService` và CORS regex `^https://[a-zA-Z0-9-]+\.trycloudflare\.com$`; chạy `pytest services/ios_web_api/tests` -> `4/4 passed`.
- `2026-12-08`: Phát hiện route tải APK thật trong `services/api/app/main.py` là `/download` và `/download/mindclock-android.apk`; bổ sung cả 2 route vào `apps/ios-pwa/nginx.conf`, rebuild `ios-pwa --no-deps` giữ nguyên phiên tunnel `https://corpus-suddenly-cons-patrol.trycloudflare.com` và xác minh `5/5` endpoint trả `200 OK`.
