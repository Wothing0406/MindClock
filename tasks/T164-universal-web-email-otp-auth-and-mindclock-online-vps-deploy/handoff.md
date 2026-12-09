# Bàn giao nhiệm vụ — T164

- **Trạng thái cuối:** `done`
- **Thay đổi chính:**
  1. **Web đa thiết bị (PC / iOS / Android) + Tải Android `.apk` + Thêm vào Màn hình chính:** Mở rộng responsive Desktop PC (`1120px`, `.desktop-nav-tabs`, lưới 2 cột `.alarms-desktop-grid`), bổ sung tab thứ 4 `Hồ sơ` (`ProfileScreen.tsx`) đồng bộ đủ 4 khu vực với App, nút tải `/download/mindclock-android.apk` và luồng `Thêm vào Màn hình chính` đa nền tảng (`IosOnboardingGuide.tsx`).
  2. **Xác thực Gmail & Quên mật khẩu mã 6 số:** Thêm migration `0017`, bảng `email_otp_codes` (SHA-256, TTL 10 phút, giới hạn 5 lần thử), mailer SMTP/Resend trên `services/api` & `services/ios_web_api`, cùng giao diện nhập OTP trên Web (`ProfileScreen.tsx`, `AuthScreen.tsx`) và App Android (`auth_screen.dart`).
  3. **Production Hosting trên VPS Linux `100.127.204.9` & Tên miền chính `https://mindclock.online`:** Trỏ toàn bộ Web & APK Android (`90,873,226` bytes) về `https://mindclock.online`, triển khai 6 container Docker Production (`postgres`, `redis`, `api`, `ios-web-api`, `ios-pwa`, `tunnel`) trên `/home/quang/MindClock` và nối Cloudflare Tunnel `404e2422-c163-4a83-9071-dc5495288404` + Workers VPC `01a25959-52a3-7162-9e77-d4a00191d02e` ra Custom Domain `mindclock.online` & `www.mindclock.online`.
- **Kiểm thử & Môi trường (`2026-12-09`):**
  - Local (Windows 11): `pytest` `4/4 passed`, `vitest` `6/6 passed`, `vite build` PASS, `flutter analyze` `0` lỗi, `flutter test` `4/4 passed`, `check_hosting_readiness.py` `HOSTING_READINESS_OK`.
  - Production (Ubuntu 24.04 VPS `100.127.204.9` + Cloudflare Edge): 6/6 container `healthy`, live HTTPS `200 OK` trên `/sw.js` (`v7`), `/godot-cafe/index.html`, `/api/v1/health`, `/v1/health`, `/download/mindclock-android.apk`.
- **Rủi ro & Lưu ý vận hành:**
  1. Để hộp thư Gmail tự động gửi thư mã 6 số thật cho mọi người dùng (hiện `SMTP_USER` / `SMTP_PASSWORD` đang để trống trong `/home/quang/MindClock/deploy/selfhost/.env`), điền Gmail + Mật khẩu ứng dụng 16 ký tự (App Password) vào `SMTP_USER` và `SMTP_PASSWORD` trên VPS rồi khởi động lại `api` & `ios-web-api`.
  2. Trên Cloudflare Dashboard của zone `mindclock.online` (`Security -> Bots`), hiện Cloudflare đang bật *Bot Fight Mode / Managed Challenge* cho các client không phải trình duyệt — trình duyệt Web (Safari/Chrome trên PC, iOS, Android) vào `https://mindclock.online` bình thường, nhưng để ứng dụng Android gốc (`dart:io`) gọi `/v1/*` trên `https://mindclock.online` không bị chặn bởi trang kiểm tra trình duyệt, nên tắt *Bot Fight Mode* (hoặc tạo WAF Skip Rule cho đường dẫn `/v1/*` và `/download/*`).
- **Commit & Nhánh từ xa:** `092891ea66ea425d36cb3e0cdc645821f233bb19` trên nhánh `main` (`origin/main`).
- **Điểm tiếp tục chính xác:** Điền `SMTP_USER` / `SMTP_PASSWORD` (Gmail App Password 16 ký tự) vào `/home/quang/MindClock/deploy/selfhost/.env` trên VPS và tắt *Bot Fight Mode* cho `/v1/*` trên Cloudflare Dashboard của `mindclock.online`.
