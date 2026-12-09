# Handoff T169

- **Trạng thái:** `done`
- **Ngày hoàn thành:** 2026-12-09
- **Môi trường kiểm chứng:** Windows 11 local (`pytest`, `vitest`, `tsc -b && vite build`, Godot 4.3 headless & WebGL2 export, Flutter Android release APK) + Linux VPS production `100.127.204.9` (`https://mindclock.online`, Docker Compose 6 containers `healthy`).
- **Tóm tắt thay đổi chính:**
  1. **Logo PNG Màn hình chính iPhone & Nhận diện thiết bị (`AC1`):** Thêm bộ PNG nền đặc `#101A30` (`apple-touch-icon.png` `180x180`, `icon-192.png`, `icon-512.png`), `orientation: "any"` trong manifest động và nâng cấp `detectIosEnvironment()` phân biệt rõ `iphone`, `ipad` (`MacIntel + maxTouchPoints >= 2`), `android`, `desktop` và trình duyệt nhúng (`Zalo/Messenger`), ẩn hoàn toàn nút tải Android trên thiết bị iOS.
  2. **Đồng bộ Avatar & Cá nhân hóa đa thiết bị (`AC2`):** Lưu `avatarId` chuẩn hóa (`avatar_*`), ảnh tải lên nén `160x160` (`customAvatarUrl`), `cafeHeroId`, `confirmedPlan`, `subjectLevels` vào `EvolvingFirestoreDoc` (`collection_name='user_personalization'`) dùng chung giữa `/v1/me` (App Android) và `/api/v1/hub` (Web iOS & danh sách thành viên Nhóm giữ chuỗi).
  3. **Xác thực Email 6 số tự động trên cả App & Web (`AC3`):** Tự động cấp và gửi mã xác thực 6 số ngay khi đăng ký tài khoản ở cả `/v1/auth/register` và `/api/v1/auth/register`; hỗ trợ `instantVerifyCode` cho chủ phiên khi VPS chưa điền khóa SMTP/Resend bên ngoài; bổ sung khung nhập mã 6 số trực tiếp trên `AuthScreen.tsx`, `SettingsModal.tsx` và `account_auth_card.dart` của Android.
  4. **Báo thức chuẩn Android, Popup Tạo Đề 3 phần & Nhóm liên thông Phòng học / Quán Cafe (`AC4`, `AC5`):** Giải `subjectCode='AUTO'` theo `TimetableSlot` hôm nay, gợi ý giờ dậy từ thời khóa biểu, chế độ reo một lần (`weekdays=[]`), 3 âm sắc chuông tăng dần, an toàn `uncertain` không tăng sai khi rớt mạng; thêm Popup Tạo Đề (`6 / 12 / 22 / 28` câu 3 phần, chọn khối lớp & chuyên đề, kiểm tra từng câu); cộng `study_care` cho Mầm Sáng khi hoàn thành ca tập trung / luyện đề; thêm nút `Vào bàn nhóm` mở thẳng kênh Quán Cafe chung `room_<groupCode>` và bật WebSocket Upgrade cho `location /v1/` trong `nginx.conf`.
  5. **Xoay ngang toàn màn hình + Joystick 360° Godot trên iPhone & Tách gọn Hồ sơ / Cài đặt (`AC6`, `AC7`):** Chuyển `window/stretch/aspect="keep"` trong `project.godot`, khóa xung đột chạm/chuột làm mất `joy_touch_idx` trên iOS WebKit, bảo toàn `window.MindClockHost`, bổ sung chế độ xoay ngang `90deg` CW (`100dvh x 100dvw`) kèm Joystick cảm ứng 360° khử góc xoay `computeLandscapeJoystickVector` nối thẳng `window._godotSetJoy(jx, jy)`; tách `ProfileScreen.tsx` thành 3 tab gọn (`Tiến độ`, `Danh hiệu`, `Bạn bè`) và hộp thoại `SettingsModal.tsx` riêng biệt.
- **Kết quả kiểm thử thực tế:**
  - `pytest services/ios_web_api/tests -q`: `7 passed` (bao gồm `test_t169_parity_avatar_email_and_icons.py`).
  - `pytest services/api/tests` (`auth`, `commitment_groups`, `me`, `community_rooms`): `41 passed`.
  - `npx vitest run` & `npm run build` (`apps/ios-pwa`): `3 files / 14 tests passed`, `tsc -b && vite build` thành công (`sw.js` `v12`).
  - `python scripts/build_godot_cafe.py`: `GODOT_HEADLESS_TEST_PASS` + xuất gói WebGL2 mới.
  - `flutter analyze --no-pub` & `flutter build apk --release`: `No issues found!`, xuất `dist/apk/mindclock-android.apk` (`90,893,678` bytes).
  - VPS Loopback (`127.0.0.1:18088`): `LOCAL_PWA=200 LOCAL_APPLE_ICON=200 LOCAL_ICON_512=200 LOCAL_GODOT=200 LOCAL_BFF=200 LOCAL_API=200 LOCAL_APK=200`.
- **Rủi ro & Lưu ý vận hành:**
  - Trên VPS hiện tại chưa điền `SMTP_PASSWORD` hoặc `RESEND_API_KEY` trong `/home/quang/MindClock/deploy/selfhost/.env`; hệ thống tự động cấp mã 6 số tức thì ngay trong phiên đăng ký/xác thực của chủ tài khoản để không chặn người dùng, và sẽ tự gửi thư thật ngay khi quản trị viên điền khóa SMTP Gmail App Password hoặc Resend API Key.
  - Người dùng iPhone từng ghim bản cũ cần xóa biểu tượng cũ trên Màn hình chính và bấm **Chia sẻ → Thêm vào MH chính** lại một lần để iOS cập nhật `apple-touch-icon.png` mới (iOS cache cứng biểu tượng lúc ghim).
- **Git Branch & Commit:** Nhánh `main`, commit `bb50169` (`bb50169f2ac562810367c0da23288d930ff16b11`, đã push lên `origin/main`).
- **Điểm tiếp tục chính xác:** Kiểm thử thực tế trên thiết bị iPhone vật lý (ghim Màn hình chính kiểm tra logo PNG, bấm `Xoay ngang` trong Quán Cafe 2D kiểm tra Joystick 360°) và điền `RESEND_API_KEY` hoặc `SMTP_USER`/`SMTP_PASSWORD` trên VPS khi cần gửi thư qua hộp thư ngoài.
