# T109 — Web Portal + Game PC chuẩn Rockstar đồng bộ Login App & Khởi tạo Code/Bridge iOS

- **Trạng thái:** `verifying`
- **Mục tiêu:**
  1. Xây dựng Web Portal riêng chuẩn Rockstar Dusk (`/`, `/play`, `/download`) nối trực tiếp login/register PostgreSQL đồng bộ tài khoản với App (`/v1/auth/login`, `/v1/auth/register`), tích hợp **Game Quán Cafe 2D + Đấu Boss mini chơi ngay trên Web PC** với đầy đủ phím di chuyển (`WASD` / mũi tên / `Shift` chạy / `E` hỏi NPC / `1-3` chiêu / `M` âm thanh / D-pad màn hình / click chuột Tap-to-Walk & Tap-to-Talk) dùng asset thật `cafe_v2` & WAV audio thật, chỉ rõ phần **Báo thức & To-do nhắc giờ** là tính năng mobile cần tải App Android/iOS.
  2. Khởi tạo cấu trúc Flutter iOS (`app/ios/`) + mã Swift platform bridges (`AppDelegate.swift`, `MindClockAlarmSchedulerIos.swift`, `MindClockPlatformBridgesIos.swift`, `Info.plist`) & nối `TargetPlatform.iOS` trong `app/lib/app.dart` theo đúng ranh giới `docs/05-future/01-ios.md`.
- **Nguồn yêu cầu:** Yêu cầu người dùng (04/12/2026): `/design-taste-frontend /game-ui-ux /ponytail` — tạo web server login đồng bộ app dẫn tới tải iOS/Android, setup & bắt đầu coding cho iOS, web kiểu Rockstar/GTA chơi game PC đủ nút di chuyển, báo thức & to-do cần tải app, kiểm kê rõ phần game & app còn thiếu.
- **Chủ sở hữu/reviewer:** MindClock Team
- **Phạm vi file dự kiến:**
  - `app/ios/**`, `app/lib/app.dart`
  - `services/api/app/main.py`, `services/api/app/web_portal.py`, `services/api/app/web/{index.html,portal.css,portal.js}`
  - `services/api/tests/test_t109_web_portal_and_auth_sync.py`
  - `app/test/t109_ios_platform_wiring_test.dart`
  - `docs/00-start/01-hien-trang.md`, `docs/download/index.html`
- **Liên quan:** `T076`, `T088`, `T105`, `T108`.
- **Source refs đã đọc:** `AGENTS.md §§1-5`, `docs/05-future/01-ios.md`, `services/api/app/main.py`, `services/api/app/routes/auth.py`, `services/api/tests/test_t088_release_gates.py`, `app/lib/app.dart`, `app/android/app/src/main/kotlin/com/mindclock/app/{MainActivity.kt,AlarmSchedulerBridgeContract.kt}`.
- **Điểm tiếp tục:** Tạo `app/ios/` + Swift bridges, xây `services/api/app/web_portal.py` + `web/{index.html,portal.css,portal.js}`, viết test & kiểm chứng thật.

## Cổng trước coding

- [x] Đã kiểm tra `AGENTS.md §1, §5`, `docs/05-future/01-ios.md` & `test_t088_release_gates.py` (không đụng `/demo`, `/product` trong production; iOS không giả lập AlarmKit hay ẩn thiếu sót thiếu Mac/Xcode).
- [x] Đã kiểm tra các MethodChannel thật của Flutter (`mindclock/alarm_scheduler`, `mindclock/study_focus`, `mindclock/study_speech`, `mindclock/media_picker`).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt hoặc ghi rõ giới hạn thiếu Mac/Xcode cho iOS build.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có kết quả thực chạy trên Windows + Docker.
- [ ] `docs/00-start/01-hien-trang.md` & `handoff.md` cập nhật đủ và push `origin/main`.
