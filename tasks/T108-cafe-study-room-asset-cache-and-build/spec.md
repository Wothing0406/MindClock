# Đặc tả nhiệm vụ T108

## Vấn đề và kết quả mong muốn

1. **Vào phòng học & phòng bạn bè từ Quán Cafe bị dài dòng (5 chạm):** Hiện ở `CafeHubScreen`, người dùng phải bấm `Vào Quán Cafe & Bắt đầu học` → tự chọn nhánh `Học cùng bạn` → bấm `Mở sảnh phòng học cùng bạn` mới thấy mã phòng, lọc phòng công khai và AI ghép nhóm. Ngoài ra `StudyCommunitySheet` chưa có ô tìm phòng công khai theo tên/mã/chủ phòng, và khi đóng `StudySpaceScreen` shell nhảy cứng về tab `Hôm nay` thay vì quay lại `Quán Cafe` nếu xuất phát từ đó.
2. **Build thật chưa mở Đấu trường trong `app.dart`:** `MindClockApp` (`app/lib/app.dart`) chưa tạo `_arenaViewModel`, làm nút mở Đấu trường trên Quán Cafe không hoạt động ở build APK thật.
3. **Thiếu chuẩn Asset ID + Clean Cache sau mỗi lượt chơi/phòng học:** Chưa có registry ánh xạ `assetId -> path` theo tag phiên (`cafe_map`, `study_room`, `arena_match`) để tự động `evict` ảnh nặng trong `PaintingBinding.instance.imageCache` và cắt gọn pool `CafeRealtimeDialogueService` khi đổi map, lưu phiên học hoặc rời Đấu trường.

Sau `T108`, người học mở thẳng **Phòng Bạn Bè / Tìm Phòng** ngay tại Quán Cafe, tìm phòng công khai theo tên/mã/chủ phòng, vào thử thách/đấu trường được ngay trên APK thật, và app tự động dọn cache theo Asset ID tag sạch sẽ sau mỗi lượt chơi/học.

## Phạm vi

- **Trong phạm vi:** Flutter UI/Domain (`CafeAssetCacheService`, `CafeRealtimeDialogueService.trimAfterTurn`, `app.dart`, `MindClockShellScreen`, `CafeHubScreen`, `CafePlayableStageCard`, `StudySpaceScreen`, `StudyCommunitySheet`, `ArenaScreen`), unit/widget tests `T108`, kiểm chứng backend `services/api` đang chạy + build `app-debug.apk`.
- **Ngoài phạm vi:** Không thay đổi schema SQL, không thêm package Pub mới, không bật mic/camera Meet thật (chỉ mở luồng đồng bộ phòng học & mời/tìm phòng chuẩn `T073`/`T094`).
- **Dữ liệu/role/quyền liên quan:** Giữ nguyên Auth token & owner scope; `Arena` & `StudySpace` không cho client tự ghi EXP/RP giả; mic/cam mặc định tắt.
- **Tài liệu chuẩn:** `docs/01-product/08-phong-hoc-ai-va-ban-be.md`, `docs/02-engineering/09-phong-hoc-realtime.md`, `docs/02-engineering/15-nguon-am-thanh-va-luat-mix-audio.md`.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Người dùng ở Quán Cafe bấm **Tìm & Vào phòng bạn bè** hoặc tương tác khu **Phòng Nhóm** | Mở thẳng `StudyCommunityHub` (lọc/tìm phòng theo tên/mã/chủ phòng, AI ghép nhóm, tạo phòng) và join xong nhảy thẳng vào `StudySpaceScreen` ở nhánh `Học cùng bạn`; đóng quay lại đúng tab `Quán Cafe` | TC-01, TC-02 |
| AC-02 | Cần nạp và dọn cache tài nguyên qua Asset ID (`map:*`, `hero:*`, `boss:*`, `item:*`, `badge:*`, `companion:*`) | `CafeAssetCacheService.resolvePath(id)` trả đúng đường dẫn hoặc `null` nếu ID sai; sau khi đánh dấu nạp theo tag (`study_room`, `arena_match`, `cafe_map`) và gọi `cleanSessionCache(...)`, các tracked keys của tag đó được `evict` khỏi `imageCache`, giới hạn cache tối đa được giữ gọn và `CafeRealtimeDialogueService` được cắt bớt | TC-03 |
| AC-03 | Lưu xong phiên học ở `StudySpaceScreen` hoặc rời `ArenaScreen` | Tự động dọn ảnh đính kèm/state tạm, tắt audio/speech đang phát, gọi `cleanSessionCache` cho tag tương ứng | TC-04 |
| AC-04 | Build thực tế & backend thực tế | `MindClockApp` khởi tạo đủ `SoloArenaViewModel` cho shell thật; `flutter analyze`, `flutter test`, `pytest`, Docker health check và `flutter build apk --debug` đều thành công | TC-05, BLD-01 |

## Hợp đồng và trường hợp biên

- Giữ nguyên toàn bộ API contract `/v1/study-rooms/*`, `/v1/cafe/npc/*`, `/v1/pvp/*`.
- Khi `initialRoom` bị đóng hoặc hết hạn, `StudySpaceScreen` tự gỡ `_roomVm.room` và vẫn giữ timer học local an toàn.
- `CafeAssetCacheService.cleanSessionCache` bảo toàn tài nguyên UI đang ghim khác tag và an toàn khi gọi lặp nhiều lần (idempotent) hoặc trong widget test headless.

## Quyết định/mâu thuẫn

- Áp dụng `/ponytail`: dùng sẵn `PaintingBinding.instance.imageCache` + `CommunityService` + `StudyCommunitySheet` sẵn có, không thêm thư viện ngoài hay tạo service trùng lặp.
