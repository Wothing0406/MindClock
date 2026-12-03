# Kế hoạch thực hiện T108

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Lập hồ sơ `tasks/T108-cafe-study-room-asset-cache-and-build/` | Đủ 6 file mẫu đúng quy chuẩn | [x] |
| 2 | Viết `CafeAssetCacheService` (Asset ID resolver + tagged `imageCache` eviction + memory cap) và `CafeRealtimeDialogueService.trimAfterTurn` | Unit test xác nhận resolve đúng + clean cache idempotent | [x] |
| 3 | Nối luồng Quán Cafe → Phòng bạn bè (`cafe-open-friend-rooms`), thêm ô tìm phòng công khai (`community-room-search-input`), nhớ tab quay lại trên `MindClockShellScreen`, gắn cleanup vào `CafePlayableStageCard`, `StudySpaceScreen`, `ArenaScreen` và cấp `_arenaViewModel` trong `app.dart` | Widget test 320dp + `flutter analyze` 0 issues | [x] |
| 4 | Chạy full `flutter test --no-pub -j 1`, `pytest` & health check backend Docker, build `flutter build apk --debug --no-pub` xuất artifact thật | Toàn bộ pass (`242/242` Flutter, `14 passed` pytest), xuất `app-debug.apk` (`166,002,071` bytes) | [x] |
| 5 | Cập nhật `docs/00-start/01-hien-trang.md`, `handoff.md`, kiểm tra links/tasks, commit & push `origin/main` | SHA khớp `origin/main` (`2ebfad4`) | [x] |
