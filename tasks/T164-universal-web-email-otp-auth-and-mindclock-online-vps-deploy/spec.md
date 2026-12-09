# Đặc tả nhiệm vụ — T164

## Tiêu chí nghiệm thu (Acceptance Criteria)

- **AC1 (Xác thực Gmail & Quên mật khẩu mã 6 số an toàn):** Có migration `0017` tạo bảng `email_otp_codes` & `email_verified_at`; cả `services/api` và `services/ios_web_api` hỗ trợ gửi mã xác thực email, xác nhận mã 6 số, gửi mã quên mật khẩu và đặt lại mật khẩu mới (băm `scrypt`, giới hạn 5 lần thử sai, hết hạn sau 10 phút); giao diện Web & Android App đều có luồng **Quên mật khẩu?** và **Xác thực email**.
- **AC2 (Web đa nền tảng PC + iOS + Android, Tải APK & Thêm vào Màn hình chính rõ ràng):** Giao diện Web responsive đẹp trên cả máy tính PC lẫn điện thoại iOS/Android, đủ 4 tab (`Hẹn giờ & Nhóm`, `Ca học`, `Quán Cafe`, `Hồ sơ`), tự nhận diện thiết bị Android/PC để hiện nút **Tải ứng dụng Android (.apk)** thật (`/download/mindclock-android.apk`) và có mục **Thêm vào Màn hình chính** rõ ràng cho cả iPhone Safari lẫn Chrome/Edge (`beforeinstallprompt`).
- **AC3 (Deploy live lên VPS Linux `100.127.204.9` với tên miền chính `https://mindclock.online`):** App Android mặc định trỏ về `https://mindclock.online` (build lại Release APK mới); bộ Docker Production chạy healthy trên VPS `100.127.204.9`; Cloudflare Tunnel & DNS `mindclock.online` + `www.mindclock.online` phản hồi live HTTPS `200 OK` cho Web, Godot 4.3 Cafe, API Health và tải APK.
