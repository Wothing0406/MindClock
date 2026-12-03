# Kế hoạch thực hiện T097

## Điểm bắt đầu

- Backend `services/api/` đã có `GeminiService`, `EduSkills-VN` adapter (`eduskills_adapter.py`) và `/v1/study/help`, nhưng chưa có router `/v1/cafe/npcs` và `/v1/cafe/npc/ask`. Đã khôi phục `.venv` Python 3.13 để chạy `pytest`.
- Assets `assets/cafe_v2/npc_ai_config.json` và 4 file `map-bundle.json` đã có đầy đủ tọa độ `rects`, `portals`, `spawns`, `interactions`, nhưng app Flutter chưa có movement/collision physics hay màn cafe 2D chơi được.

## Các bước nhỏ

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Khôi phục `.venv` backend & chạy baseline `pytest`; hoàn tất hồ sơ `T097` | `.venv` chạy `pytest` xanh | [x] |
| 2 | Viết `cafe_npc_catalog.py`, `GeminiService.ask_cafe_npc`, schemas & routes `/v1/cafe/npcs`, `/v1/cafe/npc/ask` + `test_cafe_npc_gemini.py` | `pytest` pass đầy đủ (mock + error 429/401/404 + contract 14 NPC) | [x] |
| 3 | Viết `cafe_map_spec.dart` (tọa độ chuẩn 4 map + 14 NPC) và `cafe_movement_engine.dart` (Foot-Hitbox, tách trục X/Y, anti-snag corner nudge, NPC solid, portal travelDirection, anti-tunneling sub-step) | Unit test va chạm & anti-snag pass 100% | [x] |
| 4 | Viết `CafeNpcGateway` (`RemoteCafeNpcGateway` + `DebugFixtureCafeNpcGateway`), UI `CafePlayableStageCard` + `CafeNpcDialogueDialog`, gắn vào `CafeHubScreen` + `App`/`Shell` | Điều khiển kéo/D-pad mượt, xem được hitbox/lý do chặn, hỏi Gemini NPC chạy thật và test widget `320dp` pass | [x] |
| 5 | Chạy toàn bộ `pytest`, `flutter analyze --no-pub`, `flutter test --no-pub -j 1`, `check_docs_links.py`, `check_task_records.py`, cập nhật `handoff.md` và commit/push | Toàn bộ cổng kiểm tra pass, không lộ secret | [x] |

## Rủi ro và đường lui

- **Rủi ro Gemini key free-tier hoặc mạng chậm khi gọi `/v1/cafe/npc/ask`:** Fallback rule-based riêng cho từng NPC luôn trả `200` kèm `isFallback: true` và `vietsubLines` ngắn gọn không làm treo nhân vật/UI.
- **Rủi ro vòng lặp portal khi vừa chuyển phòng:** Spawn điểm đến luôn cách `portal.rect` hoặc chỉ mở portal khi `dot(inputDir, travelDirection) > 0.35` + latch cho đến khi chân rời khỏi vùng portal.
