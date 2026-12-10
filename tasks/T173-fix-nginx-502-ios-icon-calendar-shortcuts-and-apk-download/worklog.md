# Worklog — T173

- **2026-12-10 (Phân tích log trực tiếp trên VPS `100.127.204.9`):**
  - Phát hiện `selfhost-ios-pwa-1` Nginx giữ IP cũ `172.22.0.4:8010` sau khi recreate `api` + `ios-web-api` lúc bật SMTP OxMail, gây `502 Bad Gateway` cho `/api/v1/auth/login`, `/api/v1/pwa/manifest.webmanifest` và `/download/mindclock-android.apk`.
  - Phát hiện `sw.js` (`v12`) chưa bỏ qua `/download/*`, khiến yêu cầu tải APK rơi vào `req.mode === 'navigate'`.
  - Phát hiện `.ics` thiếu `VTIMEZONE` / `DTSTAMP` và trả `401 JSON` khi chưa đăng nhập; `SettingsModal.tsx` chặn `hub &&`; iOS 15–18 từ chối tệp `.shortcut` chưa ký.
- **2026-12-10 (Sửa triệt để & Kiểm thử):**
  - Thêm `resolver 127.0.0.11 valid=5s ipv6=off;` + biến upstream động và mount trực tiếp `dist/apk` vào `ios-pwa` Nginx.
  - Tạo `/manifest.webmanifest` tĩnh, cập nhật `index.html` (`crossorigin="use-credentials"`, `apple-touch-icon` mặc định + `180x180` + `precomposed` với `?v=173`) và nâng `sw.js` lên `v13`.
  - Bổ sung `VTIMEZONE` + `DTSTAMP` chuẩn RFC 5545, hỗ trợ `.ics` không cần token trả `200 text/calendar`, mở `.ics` trực tiếp ngay trong Safari, sửa `SettingsModal` khi `hub == null` và hiển thị công thức Tự động hóa 3 bước kèm nút `Mở Phím tắt`.
  - Vượt qua `21/21` Vitest (5 file) và `tsc -b && vite build` 0 lỗi; cập nhật `deploy_to_vps.py` giữ nguyên cấu hình OxMail `hotro@mindclock.online`.
