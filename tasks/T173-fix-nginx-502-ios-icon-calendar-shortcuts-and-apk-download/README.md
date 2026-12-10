# T173 — Khắc phục lỗi Nginx 502 khi đổi IP container, Logo Màn hình chính iOS, Đồng bộ lịch `.ics`, Phím tắt/Cài đặt báo thức và Tải APK Android

- **Trạng thái:** `done`
- **Owner:** AI Agent
- **Created:** 2026-12-10
- **Roadmap Slice:** R1 / Production Reliability, iOS Home Screen Icon, Calendar `.ics` & Shortcuts UX, Android Direct APK Delivery

## Mục tiêu
1. Triệt tiêu lỗi `502 Bad Gateway` khi khởi động lại `api` / `ios-web-api` bằng Docker DNS resolver động (`127.0.0.11`) trong `apps/ios-pwa/nginx.conf`, và phục vụ trực tiếp `mindclock-android.apk` từ Nginx (`sendfile`, `Accept-Ranges`).
2. Khắc phục lỗi thiếu logo MindClock khi Thêm vào Màn hình chính iOS bằng `/manifest.webmanifest` tĩnh, `crossorigin="use-credentials"`, đầy đủ thẻ `apple-touch-icon` (có và không có `sizes`) kèm `?v=173`, và nâng Service Worker lên `v13` (loại trừ `/download/*`, `*.apk`, `*.ics`).
3. Khắc phục lỗi `"URL không hợp lệ"` khi đồng bộ lịch trên iOS (thêm `BEGIN:VTIMEZONE` chuẩn RFC 5545, không trả `401 JSON` trên `.ics`, hỗ trợ tạo/tải `.ics` trực tiếp ngay trong Safari kể cả khi chưa đăng nhập).
4. Khắc phục lỗi Cài đặt thiết bị không mở khi `hub == null` và thay tệp `.shortcut` chưa ký (bị iOS 15–18 từ chối) bằng luồng chép liên kết + mở thẳng ứng dụng Phím tắt (`shortcuts://`) kèm công thức Tự động hóa 3 bước rõ ràng.
