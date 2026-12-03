# Kế hoạch thực hiện T102

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Tạo hồ sơ `T102` | Đầy đủ spec/plan/tests | [x] |
| 2 | Tách `CafeGameSettingsPanel` + `showCafeGameSettingsSheet` ra `app/lib/ui/features/cafe/views/cafe_game_settings_panel.dart` | Không nhân đôi code slider/graphics giữa tab `Tôi` và `Quán Cafe` | [x] |
| 3 | Phân tách Setting App vs Setting Game tại `MeGuestScreen` (thêm bộ lọc `Tất cả / App / Game`) và gắn `cafe-open-game-settings-sheet` tại `CafeHubScreen` | Rõ ràng, giữ đủ key cũ của `T099`/`T096` | [x] |
| 4 | Viết `t102_separate_app_and_game_settings_test.dart`, cập nhật `01-hien-trang.md`, chạy `flutter analyze`, full `flutter test`, `check_docs_links.py`, `check_task_records.py` | Pass `230/230` Flutter tests | [x] |
| 5 | Commit & push lên `origin/main` và ghi SHA vào `handoff.md` | SHA khớp `origin/main` | [x] |
