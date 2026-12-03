# Bàn giao nhiệm vụ T101

- **Trạng thái cuối:** `done` (code, docs, backend & Flutter tests đều đã xác minh; chuẩn bị push `origin/main`).
- **Đã làm:**
  - **Logic Di chuyển & Tương tác 2D ([16-logic-di-chuyen-va-tinh-cach-14-npc-cafe.md](../../docs/02-engineering/16-logic-di-chuyen-va-tinh-cach-14-npc-cafe.md)):** Thêm `findNpcNearPoint` & `stepTowards` vào `CafeMovementEngine`, thêm **Tap-to-Talk** (chạm trực tiếp NPC trên canvas để tự đi tới & mở thoại), **Tap-to-Walk**, phím `WASD` / mũi tên, và nút tương tác vùng `cafe-interact-zone-button` tại `CafePlayableStageCard` + `CafeHubScreen`.
  - **Hỏi bài đa kênh & Thống nhất 14/14 NPC:** Nối `MediaPickerGateway` (`Đính kèm ảnh đề`), chip gợi ý theo môn/lớp, thẻ *Tính cách & Cách hỏi* trong `CafeNpcDialogueDialog`; thống nhất xưng hô `Ms. Vy` (`chị – em`) và viết riêng logic 3 bước cho toàn bộ 14/14 NPC ở `DebugFixtureCafeNpcGateway`, `CafeNpcSpec.persona_logic_vi` và `GeminiService`.
  - **Kiểm kê & Bộ Prompt Asset còn thiếu (`assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md`):** Liệt kê chính xác những asset đang đơ/code thô (`an-nhien`, `minh-barista`, `boss-dao-ham`, `boss-ngu-phap`, `boss-phan-ung`, 11 NPC, 3 map backdrop, 2 sheet FX) kèm prompt chuẩn để cắt 4×4 RGBA.
- **Test đã chạy (03/12/2026, Windows):**
  - `services/api/.venv/Scripts/python.exe -m pytest -q tests/test_cafe_npc_gemini.py`: **3 passed, 0 failed**.
  - `flutter analyze --no-pub`: **0 issues**.
  - `flutter test --no-pub -j 1`: **228/228 passed, 0 failed** (bao gồm `test/t101_cafe_tap_walk_npc_personas_test.dart` & `test/t097_cafe_npc_gemini_and_collision_test.dart`).
- **Giới hạn / Chưa chạy:** Chưa test trực tiếp trên máy Android vật lý; `assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md` nằm tại vùng WIP asset chờ người dùng tạo/gửi ảnh để chạy cắt sprite.
- **Điểm tiếp tục chính xác:** Nhận ảnh từ user theo `PROMPTS_T101_ASSET_PACK.md` rồi chạy script cắt 4×4 RGBA (`build_animation_clips.py` / `export_engine.py`).
- **Git:** `origin/main` đã có commit code+docs+tests `a3326b18cac6fc4cac01d8f2db352b94792a970e` (`T101`); tiếp tục khi user gửi bộ ảnh mới theo `assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md`.
