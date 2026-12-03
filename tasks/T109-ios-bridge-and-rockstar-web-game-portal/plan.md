# Kế hoạch thực hiện T109

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Tạo hồ sơ `tasks/T109-ios-bridge-and-rockstar-web-game-portal/` | Đủ 6 file mẫu đúng chuẩn | [x] |
| 2 | Khởi tạo `app/ios/` (`flutter create --platforms=ios --no-overwrite .`), viết Swift bridges (`MindClockAlarmSchedulerIos.swift`, `MindClockPlatformBridgesIos.swift`, `AppDelegate.swift`, `Info.plist`) & bật `TargetPlatform.iOS` ở `app/lib/app.dart` | Đủ 4 MethodChannels iOS + `t109_ios_platform_wiring_test.dart` PASS | [x] |
| 3 | Tạo `services/api/app/web_portal.py` + `services/api/app/web/{index.html,portal.css,portal.js}` phong cách Rockstar Dusk (`/design-taste-frontend` + `/game-ui-ux`), phục vụ `/`, `/play`, `/cafe-assets/*`, `/cafe-audio/*`, Login/Register đồng bộ App, tải APK/iOS & playable PC Game đầy đủ `WASD`/mũi tên/D-pad/chuột/thoại NPC/Boss | Có contract tests `pytest` xanh & chặn path traversal | [x] |
| 4 | Chạy `pytest` (`33 passed`), `flutter analyze` (`0` issues), `flutter test --no-pub -j 1` (`244/244` PASS), `check_docs_links.py`, `check_task_records.py` | Toàn bộ xanh không hồi quy | [x] |
| 5 | Cập nhật `docs/00-start/01-hien-trang.md`, `handoff.md`, liệt kê trung thực phần thiếu của Game/App/iOS, commit & push `origin/main` | SHA khớp `origin/main` (`8a5c590`) | [x] |
