# Spec — T173

## Acceptance Criteria
- **AC1 (Zero 502 on Container Restart & Fast Direct APK):** `apps/ios-pwa/nginx.conf` dùng `resolver 127.0.0.11 valid=5s ipv6=off;` + biến upstream động cho `/api/`, `/ws/`, `/v1/`, `/health`; `/download/mindclock-android.apk` trả trực tiếp file APK tĩnh `application/vnd.android.package-archive` (`200 OK`, đúng kích thước `~86.9MB`), không bị `sw.js` bắt nhầm.
- **AC2 (iOS Home Screen Logo & Manifest):** `GET /manifest.webmanifest` và `GET /apple-touch-icon.png?v=173` trả `200 OK` trực tiếp từ Nginx không phụ thuộc backend; `index.html` có `apple-touch-icon` mặc định + `180x180` + `apple-touch-icon-precomposed` và `crossorigin="use-credentials"`.
- **AC3 (Valid iOS Calendar `.ics` Sync):** `GET /api/v1/shortcuts/alarms-feed.ics` luôn trả `200 text/calendar` có `BEGIN:VTIMEZONE` (`Asia/Ho_Chi_Minh`) kể cả khi có hoặc không có `token`, đồng thời giao diện Web hỗ trợ thêm trực tiếp tệp `.ics` vào Lịch iPhone ngay trong phiên Safari.
- **AC4 (Working Settings, Alarms & Shortcuts UX):** Tab `Thiết bị & Chuông` trong `SettingsModal.tsx` mở được hướng dẫn cài đặt ngay cả khi `hub == null` (chế độ khách/ngoại tuyến); không tải tệp `.shortcut` chưa ký khi chưa cấu hình link iCloud đã ký; nút tải bản Android hiện rõ trên màn đăng nhập & cài đặt của thiết bị Android.
