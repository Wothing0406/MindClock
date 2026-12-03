# T101 — Logic Tap-to-Walk/Talk 2D, Nút Tương tác Vùng, Đính kèm Ảnh Đề & Tính cách 14 NPC

- **Trạng thái:** `done`
- **Mục tiêu:** Làm rõ & nâng cấp trải nghiệm điều khiển nhân vật 2D trong Quán Cafe (Tap-to-Walk, Tap-to-Talk vào NPC, phím mũi tên/`WASD`, nút tương tác vùng), luồng hỏi bài có đính kèm ảnh + gợi ý theo môn/lớp, đồng bộ logic **tính cách + cấu trúc trả lời 3 bước** cho đủ 14/14 NPC giữa backend Gemini và offline fallback Flutter, kèm kiểm kê hiện trạng asset & bộ prompt hoàn chỉnh cho user tự tạo ảnh thiếu (`PROMPTS_T101_ASSET_PACK.md`).
- **Nguồn yêu cầu:** Yêu cầu người dùng (03/12/2026): hỏi & yêu cầu rõ ràng logic di chuyển, cách bấm nói chuyện NPC, cách hỏi bài, logic phong cách + tính cách rõ nét cho từng NPC, và kiểm kê + prompt tạo ảnh cho các nhân vật cũ bị tĩnh, 3 map thô và hiệu ứng FX.
- **Chủ sở hữu/reviewer:** MindClock Team
- **Phạm vi file dự kiến:**
  - `docs/02-engineering/16-logic-di-chuyen-va-tinh-cach-14-npc-cafe.md`
  - `docs/00-start/01-hien-trang.md`
  - `app/lib/domain/cafe/cafe_movement_engine.dart`
  - `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`
  - `app/lib/ui/features/cafe/views/cafe_hub_screen.dart`
  - `app/lib/ui/features/cafe/views/cafe_npc_dialogue_sheet.dart`
  - `app/lib/ui/features/guest_shell/views/mindclock_shell_screen.dart`
  - `app/lib/data/debug/debug_fixture_cafe_npc_gateway.dart`
  - `services/api/app/services/cafe_npc_catalog.py`
  - `services/api/app/services/gemini_service.py`
  - `app/test/t101_cafe_tap_walk_npc_personas_test.dart`
  - `services/api/tests/test_cafe_npc_gemini.py`
- **Liên quan:** `T097`, `T100`.
- **Source refs đã đọc:** `app/lib/domain/cafe/cafe_movement_engine.dart`, `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`, `app/lib/ui/features/cafe/views/cafe_npc_dialogue_sheet.dart`, `app/lib/data/debug/debug_fixture_cafe_npc_gateway.dart`, `services/api/app/services/cafe_npc_catalog.py`, `services/api/app/services/gemini_service.py`.
- **Điểm tiếp tục:** Khi người dùng tạo và gửi ảnh mới theo `assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md`, chạy bộ cắt RGBA 4×4 (`build_animation_clips.py`, `export_engine.py`, `extract_prop_pack.py`) để thay thế 3 nhân vật tĩnh cũ, 2 Boss, 11 NPC, 3 Map backdrop và 2 sheet FX.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại.
- [x] Đã phát hiện mâu thuẫn (`Ms. Vy` lệch xưng hô, 6 NPC gộp chung, thiếu Tap-to-Talk & đính kèm ảnh).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường.
- [x] Docs chuẩn được cập nhật.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.
