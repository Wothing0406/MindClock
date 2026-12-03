# Kế hoạch thực hiện T101

## Điểm bắt đầu

- Đã có `CafeMovementEngine`, `CafePlayableStageCard`, `CafeNpcDialogueDialog`, `DebugFixtureCafeNpcGateway`, `cafe_npc_catalog.py`, `gemini_service.py`.

## Các bước nhỏ

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Tạo `tasks/T101-...` & doc chuẩn `docs/02-engineering/16-logic-di-chuyen-va-tinh-cach-14-npc-cafe.md` | Docs & task spec hợp lệ | [x] |
| 2 | Thêm `findNpcNearPoint` & `stepTowards` vào `CafeMovementEngine`, thêm Tap-to-Walk/Talk, keyboard nav & `cafe-interact-zone-button` vào `CafePlayableStageCard` + `CafeHubScreen` | Tap NPC mở thoại, chạm sàn đi mượt qua va chạm | [x] |
| 3 | Nâng cấp `CafeNpcDialogueDialog` (thẻ Tính cách, đính kèm ảnh, gợi ý theo môn/lớp) + đồng bộ 14/14 persona ở `DebugFixtureCafeNpcGateway`, `cafe_npc_catalog.py`, `gemini_service.py` | 14/14 NPC phân biệt rõ xưng hô & phong cách theo intent | [x] |
| 4 | Viết `t101_cafe_tap_walk_npc_personas_test.dart`, mở rộng `test_cafe_npc_gemini.py`, chạy `pytest`, `flutter analyze`, `flutter test`, `check_docs_links.py`, `check_task_records.py` | Pass `3/3` pytest, `228/228` Flutter tests & link check | [x] |
| 5 | Commit & push `T101` lên `origin/main` và ghi SHA vào `handoff.md` | Remote cập nhật sạch | [x] |

## Rủi ro và đường lui

- Auto-walk Timer được hủy ngay khi chạm đích, khi bị kẹt hoàn toàn, khi mở dialog hoặc `dispose()` để tránh rò timer.
