# Bàn giao nhiệm vụ T109

- **Trạng thái cuối:** `done`
- **Đã làm:**
  - Dựng Web Portal chuẩn Rockstar Dusk (`services/api/app/web/{index.html,portal.css,portal.js}`, `web_portal.py`) phục vụ `/`, `/play`, `/download`, `/cafe-assets/*`, `/cafe-audio/*`, tích hợp Login/Register đồng bộ PostgreSQL App (`/v1/auth/*`), đồng bộ danh sách phòng học `/v1/study-rooms/public`, chơi Quán Cafe 2D + Boss mini trên PC với đủ phím (`WASD`/mũi tên/`Shift`/`E`/`1-2`/`M` + D-pad màn hình + Tap-to-Walk/Talk) và tách rõ Báo thức/To-do là tính năng chỉ có trên Mobile App.
  - Khởi tạo khung Flutter iOS (`app/ios/`) + mã Swift platform channels (`AppDelegate.swift`, `MindClockAlarmSchedulerIos.swift`, `MindClockPlatformBridgesIos.swift`, `Info.plist`, `project.pbxproj`) và nối `TargetPlatform.iOS` trong `app/lib/app.dart`.
- **File/code/docs thay đổi:**
  - `app/ios/**`, `app/.gitignore`, `app/.metadata`, `app/analysis_options.yaml`, `app/devtools_options.yaml`, `app/pubspec.lock`, `app/lib/app.dart`, `app/test/t109_ios_platform_wiring_test.dart`
  - `services/api/app/main.py`, `services/api/app/web_portal.py`, `services/api/app/web/{index.html,portal.css,portal.js}`, `services/api/tests/test_t109_web_portal_and_auth_sync.py`
  - `docs/00-start/01-hien-trang.md`, `docs/download/index.html`, `tasks/T109-ios-bridge-and-rockstar-web-game-portal/*`
- **Test đã chạy:**
  - `pytest -q tests/test_t109_web_portal_and_auth_sync.py tests/test_t088_release_gates.py tests/test_product_mobile.py tests/test_auth_jwt.py tests/test_api_v1.py tests/test_community_rooms_and_friends.py` → **33 passed, 0 failed**
  - `flutter analyze --no-pub` → **No issues found!**
  - `flutter test --no-pub -j 1` → **244/244 PASS, 0 failed**
- **Test chưa chạy/giới hạn (rất quan trọng):**
  - Chưa compile Xcode (`xcodebuild` / `flutter build ios`) hay chạy trên iPhone thật vì máy phát triển chạy Windows (không có macOS/Xcode/Apple Developer account).
  - Container Docker `api-api-1` trên cổng `8000` cần rebuild lại image thì các route Web Portal `/` mới & `/v1/cafe/*` mới chạy trực tiếp trên Docker đó.
  - Game & App còn thiếu các phần đang nằm ở backlog: `T104` (13/25 sprite/items còn lại khi quota `503`), `T106` (Boss Raid Co-op 4 nấc), `T107` (Đấu Rank mùa giải thật), WebRTC voice/video thật cho phòng học bạn bè, và Xcode signing / TestFlight / AlarmKit (iOS 26+) cho iOS.
- **Điểm tiếp tục chính xác:** Push `T109` lên `origin/main` và ghi SHA xác minh.
- **Git:** `8a5c590` (`main` -> `origin/main`, cộng commit bàn giao `done`).
