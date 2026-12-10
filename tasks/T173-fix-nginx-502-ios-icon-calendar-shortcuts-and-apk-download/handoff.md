# Handoff — T173

- **Trạng thái:** `done`
- **Ngày & Môi trường xác minh:** `2026-12-10` · Local Windows + Production VPS `quang@100.127.204.9` (`https://mindclock.online`).
- **Thay đổi đã hoàn thành:**
  1. **Triệt tiêu lỗi `502 Bad Gateway` khi đổi IP container (`apps/ios-pwa/nginx.conf`):** Bổ sung `resolver 127.0.0.11 valid=5s ipv6=off;` và biến upstream động (`$bff_upstream`, `$api_upstream`) cho `/api/`, `/ws/`, `/v1/`, `/health` để tự phân giải lại IP mỗi 5 giây khi `api` hoặc `ios-web-api` khởi động lại.
  2. **Tải APK Android trực tiếp & Không bị Service Worker chặn:** Mount `../../dist/apk:/usr/share/nginx/apk:ro` trực tiếp vào `ios-pwa` (`sendfile on`, `206 Partial Content` `Accept-Ranges: bytes`, `application/vnd.android.package-archive`), nâng `apps/ios-pwa/public/sw.js` lên `mindclock-ios-shell-v13` loại trừ hoàn toàn `/download/*`, `*.apk`, `*.ics`, `*.shortcut`, và thêm `download="MindClock-Android.apk"` ở mọi nút tải Android.
  3. **Logo Màn hình chính iOS (`index.html` + `public/manifest.webmanifest`):** Phục vụ `/manifest.webmanifest` tĩnh trực tiếp từ Nginx (`200 application/manifest+json`) kèm `crossorigin="use-credentials"`, bổ sung đầy đủ thẻ `<link rel="apple-touch-icon">` mặc định (không `sizes`), `sizes="180x180"` và `apple-touch-icon-precomposed` kèm `?v=173` để xóa cache icon cũ trên iPhone/iPad.
  4. **Đồng bộ Lịch `.ics` & Phím tắt / Cài đặt báo thức iOS:** Bổ sung `BEGIN:VTIMEZONE` (`TZID:Asia/Ho_Chi_Minh`) + `DTSTAMP` chuẩn RFC 5545, hỗ trợ `/api/v1/shortcuts/alarms-feed.ics` trả `200 text/calendar` cả khi chưa có token (thay vì `401 JSON`), mở tệp `.ics` trực tiếp ngay trong phiên Safari (tránh lỗi `webcal://` *"URL không hợp lệ"*), sửa lỗi `hub &&` chặn nút `Cài Màn hình chính` trong `SettingsModal.tsx`, và thay tệp `.shortcut` chưa ký (bị iOS 15–18 từ chối) bằng công thức Tự động hóa 3 bước kèm nút `Mở Phím tắt` (`shortcuts://`).
- **Bằng chứng kiểm thử & Triển khai:**
  - Web: `21/21` Vitest passed (`5/5` files) + `tsc -b && vite build` `0` lỗi.
  - Backend BFF: `IOS_WEB_API_ICS_OK` + giữ nguyên cấu hình SMTP OxMail `hotro@mindclock.online:465`.
  - Live VPS `http://127.0.0.1:18088`: `1_MANIFEST: 200`, `2_ICON: 200 image/png 25694`, `3_AUTH_PROVIDERS: 200 True`, `4_V1_HEALTH: 200`, `5_ICS: 200 text/calendar HAS_VTIMEZONE: True`, `6_APK_RANGE: 206 bytes 0-15/91123170 PK\x03\x04`.
- **Rủi ro & Lưu ý vận hành:**
  - Trên Cloudflare Dashboard của `mindclock.online` hiện đang bật công tắc **Bot Fight Mode** (`Security -> Bots -> Bot Fight Mode`), khiến Cloudflare trả trang HTML `403 Just a moment...` cho kết nối API gốc từ ứng dụng Android (`dart:io`). Người dùng tắt công tắc **Bot Fight Mode** trên Cloudflare Dashboard là App Android kết nối trực tiếp vào `https://mindclock.online/v1/*` ngay lập tức.
- **Nhánh & Commit GitHub:** Nhánh `main` (đồng bộ `origin/main` ngay trong commit `T173`).
- **Điểm tiếp tục chính xác:** Tắt công tắc **Bot Fight Mode** tại `Cloudflare Dashboard -> mindclock.online -> Security -> Bots`, xóa icon cũ ngoài Màn hình chính iPhone rồi mở lại `https://mindclock.online` trên Safari và chọn **Chia sẻ -> Thêm vào MH chính** để nhận logo mới.
