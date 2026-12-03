# T108 — Hoàn thiện Quán Cafe vào học, Phòng bạn bè, Asset ID Cache Cleanup & Build thật

- **Trạng thái:** `verifying`
- **Mục tiêu:** Rút gọn luồng vào học & tìm/vào phòng bạn bè ngay từ Quán Cafe (1 chạm mở Sảnh phòng bạn bè + ô tìm phòng công khai theo tên/mã/chủ phòng), chuẩn hóa **Asset ID + Clean Cache** sau mỗi lượt chơi/phòng học (`CafeAssetCacheService` + `CafeRealtimeDialogueService.trimAfterTurn`), cấp `_arenaViewModel` thật trong `MindClockApp` (`app.dart`), và build/kiểm chứng APK + backend Docker thật.
- **Nguồn yêu cầu:** Yêu cầu người dùng (04/12/2026): `/game-ai /video2dsprite /game-art /game-ui-ux /game-design /create-game-assets /audio-design /ponytail` — hoàn thiện luồng Quán Cafe vào học / thử thách phòng học / tìm và vào phòng bạn bè, logic asset ID + clean cache sau mỗi lượt, build & kiểm chứng môi trường thật.
- **Chủ sở hữu/reviewer:** MindClock Team
- **Phạm vi file dự kiến:**
  - `app/lib/domain/cafe/cafe_asset_cache_service.dart`
  - `app/lib/domain/services/cafe_realtime_dialogue_service.dart`
  - `app/lib/app.dart`
  - `app/lib/ui/features/guest_shell/views/mindclock_shell_screen.dart`
  - `app/lib/ui/features/cafe/views/{cafe_hub_screen.dart,cafe_playable_canvas.dart}`
  - `app/lib/ui/features/study_focus/views/{study_space_screen.dart,study_community_sheet.dart}`
  - `app/lib/ui/features/arena/views/arena_screen.dart`
  - `app/test/t108_cafe_friend_room_and_asset_cache_test.dart`
  - `docs/00-start/01-hien-trang.md`
- **Liên quan:** `T073`, `T094`, `T097`, `T101`, `T103`, `T105`.
- **Source refs đã đọc:** `docs/01-product/08-phong-hoc-ai-va-ban-be.md`, `docs/02-engineering/09-phong-hoc-realtime.md`, `docs/02-engineering/15-nguon-am-thanh-va-luat-mix-audio.md`, `app/lib/app.dart`, `app/lib/ui/features/cafe/views/cafe_hub_screen.dart`, `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`, `app/lib/ui/features/study_focus/views/study_space_screen.dart`, `app/lib/ui/features/study_focus/views/study_community_sheet.dart`, `app/lib/ui/features/guest_shell/views/mindclock_shell_screen.dart`.
- **Điểm tiếp tục:** Đã PASS `flutter analyze` (0 issues), `242/242` Flutter tests, `14 passed` pytest & `app-debug.apk`; tiến hành commit + push `origin/main` và cập nhật SHA xác minh.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại.
- [x] Đã phát hiện thiếu `_arenaViewModel` trong `app/lib/app.dart`, thiếu nút vào thẳng Sảnh phòng bạn bè từ Quán Cafe, thiếu ô tìm tên/mã phòng công khai ở `StudyCommunitySheet`, và thiếu dọn `imageCache` / RAM cache theo Asset ID tag sau lượt chơi.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt hoặc ghi rõ phần chưa đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường; test không chạy có lý do.
- [x] Docs chuẩn/API/schema được cập nhật nếu hành vi thay đổi.
- [ ] `handoff.md` nêu cách kiểm tra, SHA commit & push xác minh.
