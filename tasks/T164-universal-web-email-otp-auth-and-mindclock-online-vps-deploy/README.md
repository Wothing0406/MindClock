# T164 — Nâng Cấp Web Đa Thiết Bị (PC / iOS / Android) Đồng Bộ Đủ Tab Như App + Tải APK + Thêm Vào Màn Hình Chính, Xác Thực Email & Quên Mật Khẩu Mã 6 Số, Và Deploy Production Lên VPS Linux Với Tên Miền Chính `mindclock.online`

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Xác thực Email (Gmail) & Quên mật khẩu gửi mã 6 số về hộp thư (`0017`, `services/api`, `services/ios_web_api`, `AuthScreen.tsx`, `ProfileScreen.tsx`, `auth_screen.dart`):**
     - Bổ sung migration `0017_email_otp_verification_and_password_reset.py` (cột `email_verified_at` trên `local_auth_accounts` và bảng `email_otp_codes` băm SHA-256, TTL 10 phút, tối đa 5 lần nhập sai, chống spam gửi lại 60 giây).
     - Triển khai dịch vụ gửi mã 6 số qua SMTP TLS (`smtp.gmail.com:587` / App Password) hoặc Resend HTTPS API trên cả `services/api` (`/v1/auth/email/*`, `/v1/auth/password/*`) lẫn `services/ios_web_api` (`/api/v1/auth/email/*`, `/api/v1/auth/password/*`), kèm giao diện **Quên mật khẩu?** và **Xác thực Gmail** trên cả Web và Android App.
  2. **Đồng bộ giao diện Web dùng tốt trên cả PC, iPhone/iPad (iOS) và Android + Nút tải Android APK + Thêm ra Màn hình chính rõ ràng (`apps/ios-pwa`):**
     - Mở rộng bố cục responsive cho màn hình rộng PC (`max-width: 1120px`, thanh điều hướng rõ ràng, lưới 2 cột thoáng đãng) song song bố cục 1 tay trên điện thoại iOS/Android.
     - Bổ sung tab thứ 4 **`Hồ sơ`** đồng bộ đủ cấu trúc 4 khu vực với App (`Hẹn giờ`, `Ca học`, `Quán Cafe`, `Hồ sơ`), hiển thị khối lớp, môn học, trạng thái xác thực Gmail, phút tập trung, ví Xu, nút **Tải ứng dụng Android (.apk)** khi mở bằng Android/PC và thẻ hướng dẫn / nút 1 chạm **Thêm vào Màn hình chính** (`beforeinstallprompt` cho Android/PC + hướng dẫn trực quan cho Safari iOS).
  3. **Đặt `https://mindclock.online` làm tên miền chính cho cả Web & App Android và Deploy lên VPS Linux (`100.127.204.9`):**
     - Cập nhật URL chính thức `https://mindclock.online` trên App Android, build lại `mindclock-release.apk` / `mindclock-android.apk` trỏ thẳng về `https://mindclock.online`.
     - Tạo Cloudflare Tunnel + Workers VPC + Custom Domain `mindclock.online` & `www.mindclock.online` trên Cloudflare, đồng bộ mã nguồn + bundle Godot 4.3 + file APK sang VPS Ubuntu 24.04 (`100.127.204.9`), khởi chạy bộ 6 container Production `docker-compose.selfhost.yml` và xác minh live HTTPS.
- **Nguồn yêu cầu:** Yêu cầu trực tiếp của người dùng ngày `2026-12-09`.
- **Liên quan:** `T160`, `T161`, `T162`, `T163`.

## Cổng trước coding

- [x] Đã đọc skills `cloud-operator-setup`, `gcloud`, kiểm tra kết nối SSH tới VPS `100.127.204.9` (Ubuntu 24.04, Docker 29.7.2, Compose v5.4.0) và trạng thái zone `mindclock.online` (`active` trên Cloudflare).
- [x] Đã phân tích Luồng dữ liệu thật, 4 trạng thái UI (PC/iOS/Android, chưa cấu hình SMTP vs đã cấu hình SMTP) và bảo mật OTP (băm SHA-256, giới hạn 5 lần thử, TTL 10 phút).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả thực tế, ngày/môi trường.
- [x] Docs chuẩn (`docs/00-start/01-hien-trang.md`) cập nhật & `check_task_records.py` PASS.
- [x] `handoff.md` ghi SHA đã push lên `origin/main`.
