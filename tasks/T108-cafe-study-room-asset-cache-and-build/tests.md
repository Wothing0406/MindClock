# Kế hoạch và kết quả kiểm thử T108

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Mount `MindClockShellScreen` tab `Quán Cafe`, bấm `cafe-open-friend-rooms`, tìm `PHY11A` trong `community-room-search-input`, chọn vào `room_vat_ly_11` và đóng `StudySpaceScreen` | Mở thẳng `StudyCommunitySheet`, lọc đúng phòng `Ôn Dao động cơ nâng cao`, vào `StudySpaceScreen` (`Học cùng bạn`), đóng quay lại `cafe-hub-screen` | `flutter test --no-pub -j 1` (`t108_cafe_friend_room_and_asset_cache_test.dart`, Windows) | **PASS** (`04/12/2026`) |
| TC-02 | AC-01 | `MindClockApp` khởi tạo thật có cấp `SoloArenaViewModel` và bấm `cafe-open-arena-from-cafe` | Mở được `arena-hub-scroll` trên shell production | `flutter test --no-pub -j 1` (Windows) | **PASS** (`04/12/2026`) |
| TC-03 | AC-02 | Gọi `CafeAssetCacheService.resolveAssetPath`, `trackAsset`, `cleanSessionCache`, và `CafeRealtimeDialogueService.trimAfterTurn` | Ánh xạ đúng prefix (`map:/hero:/boss:/item:/badge:/companion:`), từ chối path traversal, evict đúng theo tag & cắt pool thoại | `flutter test --no-pub -j 1` (Windows) | **PASS** (`04/12/2026`) |
| TC-04 | AC-03 | Kết thúc và bấm Lưu phiên học ở `StudySpaceScreen` | Dọn `trackedCount(tagStudyRoom) == 0`, xóa ảnh/text nháp & ngắt speech/audio | `flutter test --no-pub -j 1` (Windows) | **PASS** (`04/12/2026`) |
| BLD-01 | AC-04 | `flutter analyze --no-pub`, `flutter test --no-pub -j 1`, `pytest`, `flutter build apk --debug --no-pub` | 0 lỗi analyze, 242/242 tests PASS, 14 passed/1 skipped pytest, APK `166,002,071` bytes | Windows + Docker `api-api-1`/`api-postgres-1` | **PASS** (`04/12/2026`) |
