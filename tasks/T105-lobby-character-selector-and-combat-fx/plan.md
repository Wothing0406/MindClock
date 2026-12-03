# Kế hoạch thực hiện T105

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Viết `docs/04-game/07-lo-trinh-chon-tuong-boss-rank-va-hieu-ung-chieu.md` + tạo hồ sơ `T105`, `T106`, `T107` | Full thiết kế + `check_task_records.py` xanh | [x] |
| 2 | Sync runtime asset từ `assets/cafe_v2/` vào `app/assets/cafe_v2/` + khai báo `app/pubspec.yaml` | Đủ `19` nhân vật/boss, `5` maps, `16` items, `6` badges | [x] |
| 3 | Tạo `CafePlayableRoster` + gắn Lobby Character Selector vào `CafeHubScreen`, `CafeGameSettingsPanel`, `CafePlayableStageCard` & nối cổng `ArenaScreen` ở `MindClockShellScreen` | Chọn được 6 nhân vật ở Lobby & sân Cafe hiện map/sprite thật | [x] |
| 4 | Nâng cấp `_Projectile` (quỹ đạo parabol + 3 hạt năng lượng + xoay) & `_HitSpark` (4 tia nổ + badge sát thương nổi) trong `ArenaStageWidget` | Đạt `t091`, `t105`, `flutter analyze`, `238/238` `flutter test` | [x] |
| 5 | Cập nhật docs + `handoff.md`, commit & push lên `origin/main` | SHA khớp `origin/main` (`8446764`) | [x] |
