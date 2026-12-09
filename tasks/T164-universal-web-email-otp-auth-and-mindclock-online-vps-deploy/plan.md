# Kế hoạch thực hiện — T164

- [x] Khởi tạo hồ sơ `tasks/T164-universal-web-email-otp-auth-and-mindclock-online-vps-deploy/`.
- [x] Tạo migration `0017_email_otp_verification_and_password_reset.py` và triển khai API + Mailer cho Xác thực Gmail & Quên mật khẩu mã 6 số trên `services/api` và `services/ios_web_api`.
- [x] Nâng cấp `apps/ios-pwa` (giao diện responsive PC + iOS + Android, tab `Hồ sơ`, nút tải Android APK, Thêm vào Màn hình chính đa thiết bị, UI Xác thực email & Quên mật khẩu) + bổ sung UI Quên mật khẩu trên `app/lib/ui/features/guest_shell/views/auth_screen.dart`.
- [x] Cập nhật domain chính `https://mindclock.online` trên App Android & cấu hình self-host, chạy test Python/Vitest/Flutter và build lại Release APK (`90,873,226` bytes) trỏ về `https://mindclock.online`.
- [x] Tạo Cloudflare Tunnel `mindclock-online` (`404e2422-c163-4a83-9071-dc5495288404`) + Workers VPC (`01a25959-52a3-7162-9e77-d4a00191d02e`) + Custom Domain `mindclock.online` / `www.mindclock.online`, đưa code + Godot bundle + APK lên VPS Ubuntu 24.04 (`100.127.204.9`), bật 6 container Docker Compose Production và kiểm thử live HTTPS.
- [x] Cập nhật `docs/00-start/01-hien-trang.md`, chạy `check_docs_links.py` + `check_task_records.py` và push lên `origin/main`.
