# Kế hoạch và kết quả kiểm thử T102

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Mở `MeGuestScreen` ở `320x760`, kiểm 2 section `me-app-settings-section` & `me-game-settings-section` + tap chip lọc `App` / `Game` / `Tất cả` | Hiển thị tách biệt rõ ràng; lọc `App` chỉ hiện App/Báo thức, lọc `Game` chỉ hiện Game/Cafe | `flutter test --no-pub -j 1 test/t102_separate_app_and_game_settings_test.dart` | **PASS** (03/12/2026) |
| TC-02 | AC-02 | Mở `CafeHubScreen` có `onUpdateCafeSettings`, bấm `cafe-open-game-settings-sheet`, chỉnh FPS 30 + Gia Huy & đóng sheet | Sheet mở lên, cập nhật lưu thẳng vào `CafeGraphicsSettings` và đóng nút `X` sạch sẽ | `flutter test --no-pub -j 1 test/t102_separate_app_and_game_settings_test.dart` | **PASS** (03/12/2026) |
| TC-03 | AC-03 | Kiểm toàn bộ suite `flutter test --no-pub -j 1` (gồm `T096`, `T099`, `T102`) ở `320dp` | `0 issues`, `230/230 passed`, không overflow | `flutter test --no-pub -j 1` | **PASS** (03/12/2026) |
