# Nhật ký thực hiện và vòng sửa T097

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-03 | Lập hồ sơ task `T097`, khôi phục `.venv` Python 3.13 | Interpreter 3.11 trước đây không còn | Tạo `.venv`, cài `requirements.txt` | `test_reply_speech.py` -> `9 passed` | Backend ready |
| 2 / 2026-12-03 | Viết `cafe_npc_catalog.py` (14 NPC), `GeminiService.ask_cafe_npc`, routes `/v1/cafe/npcs`, `/v1/cafe/npc/ask`; `test_tc02` fail 1 assert chuỗi fallback `anh-khoa-it` | Fallback text theo môn Tin học chứa `điều kiện biên` và `trace` | Đồng bộ assert `test_tc02` | `test_cafe_npc_gemini.py tests/test_reply_speech.py` -> `11 passed` | Backend NPC Gemini pass |
| 3 / 2026-12-03 | Tạo `cafe_map_spec.dart`, `cafe_movement_engine.dart`, `RemoteCafeNpcGateway`, `DebugFixtureCafeNpcGateway`, `CafePlayableStageCard`, `CafeNpcDialogueDialog`; sửa import `../debug/` & `mindclock_app` | Test `TC-03` đặt nhầm vị trí `(162, 238)` bên trong `barista-counter-1` | Sửa tọa độ test thành `(194, 238)` đi sang Tây đụng `npc:minh-barista` | `flutter analyze --no-pub`: `0 issues`; `flutter test --no-pub -j 1`: `212/212 passed` | Chuẩn bị cập nhật docs & push |
