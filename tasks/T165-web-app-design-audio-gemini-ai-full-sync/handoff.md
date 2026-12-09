# Bàn giao nhiệm vụ — T165

- **Trạng thái cuối:** `done`
- **Tóm tắt thay đổi:**
  - **Triệt tiêu lỗi thao tác API & Đồng bộ tài khoản/Gemini 2 chiều (`apps/ios-pwa/src/lib/apiClient.ts`, `app/lib/data/services/firebase_auth_gateway.dart`, `services/api/app/routes/auth.py`, `services/api/app/config.py`, `services/api/app/main.py`, `services/ios_web_api/app/main.py`, `deploy/selfhost/docker-compose.selfhost.yml`):** Hỗ trợ đọc song song envelope `/api/v1/*` và JSON trực tiếp `/v1/*`; báo rõ trạng thái `CF_BROWSER_CHECK` kèm nút `Tải lại trang`; thêm cầu nối Firebase password vào `/v1/auth/login` và ưu tiên đăng nhập/refresh PostgreSQL JWT trên App Android.
  - **Đồng bộ 100% Logo, Bảng màu, Vi tương tác & Âm thanh (`apps/ios-pwa/public/icons/icon-{192,512}.svg`, `apps/ios-pwa/src/components/MindClockLogo.tsx`, `apps/ios-pwa/src/styles.css`, `apps/ios-pwa/src/lib/soundEngine.ts`):** Vector `MindClockBrandMark` 1:1 với App, hệ màu `MindClockTheme` Sáng ấm / Đêm sâu (`[data-theme="dark"]`), hiệu ứng `mc-enter` / xúc giác nhấn nút, và bộ trộn âm thanh decibel `slider^2` 4 bus kèm ducking `-12 dB` tự động khi trợ giảng đọc giọng nói.
  - **Clone đầy đủ tính năng học tập & Gemini AI của App lên Web (`apps/ios-pwa/src/components/{TodayHeroAndTimetableCard,AiPracticeAndTutorScreen,AuthScreen,AlarmsAndGroupsScreen,FocusShiftScreen,ProfileScreen}.tsx`, `apps/ios-pwa/src/App.tsx`, `apps/ios-pwa/public/sw.js`):** Đồng hồ sống `HH:MM:SS`, Ví Xu/Thẻ bảo lưu/Vé phá chuông, Thời khóa biểu 7 ngày + Đọc ảnh TKB, Luyện đề 3 phần có đếm giờ thật + hình vẽ + KaTeX + chấm ảnh bài làm + Sổ tay lỗi sai, Trợ giảng từng bước + Nghe giảng, 6 Cố vấn Quán Cafe, Hồ sơ bậc mùa giải + Bảng xếp hạng tuần.
- **Kiểm thử & Môi trường (`2026-12-09`, Windows 11 + Linux VPS Ubuntu 24.04 `100.127.204.9`):**
  - `pytest services/ios_web_api/tests -q`: `4 passed`
  - `vitest run` (`apps/ios-pwa`): `7 passed` (`0` từ kỹ thuật cấm trên giao diện)
  - `npm run build` (`apps/ios-pwa`): `tsc -b && vite build` thành công
  - `flutter analyze --no-pub` & `flutter test` (`t111`, `t161`, `t164`): `No issues found!`, `4/4 passed`
  - Release APK `dist/apk/mindclock-android.apk`: `90,873,226` bytes
  - Live VPS & Cloudflare Edge HTTPS: 6/6 container healthy, `sw.js` (`mindclock-ios-shell-v8`), `icon-192.svg` (`MindClockBrandMark`), `/api/v1/health`, `/v1/health` (PostgreSQL + Gemini `gemini-3-flash-preview` / `gemini-3.5-flash-lite`), `/download/mindclock-android.apk` đều trả `200 OK`.
- **Rủi ro & Lưu ý vận hành:**
  - Trên Cloudflare Dashboard của tên miền `mindclock.online` (`Security -> Bots`), chủ sở hữu domain nên tắt **Bot Fight Mode** (hoặc tạo WAF Skip Rule cho đường dẫn `/api/*` và `/v1/*`) để Cloudflare không bật trang kiểm tra trình duyệt (`403 Just a moment`) với các request `POST` từ trình duyệt nhúng như Zalo iOS hoặc mạng di động lạ.
- **Git / Remote:** Đã commit và push lên nhánh `origin/main` tại commit `62220a2` (`62220a2d52d2fbce132190cfb0a6957d7dba79e5`).
- **Điểm tiếp tục chính xác:** Toàn bộ Web `https://mindclock.online` và bản cài `mindclock-android.apk` đã đồng bộ 100% giao diện, thương hiệu, âm thanh và tính năng Gemini AI trên cùng cơ sở dữ liệu PostgreSQL của VPS `100.127.204.9`; bước tiếp theo (nếu cần) là gắn mật khẩu ứng dụng Gmail SMTP (`SMTP_USER`, `SMTP_PASSWORD`) vào `/home/quang/MindClock/deploy/selfhost/.env` để gửi mã OTP 6 số trực tiếp về hộp thư bên ngoài.
