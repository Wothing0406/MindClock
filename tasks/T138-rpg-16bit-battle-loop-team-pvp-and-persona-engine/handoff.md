# Bàn giao nhiệm vụ — T138

- **Trạng thái cuối:** `done`
- **Tóm tắt thay đổi chính:**
  1. **Luồng Trận Đánh Boss Chuẩn Game RPG 16-Bit (Co-op Party 2–4 & Solo):** Xây dựng `services/api/app/services/rpg_battle_arena_service.py` + endpoints `/v1/rpg/raids/*` và giao diện tương ứng trên Godot 4.3 (`raid_lobby_modal` + `_rpg_battle_hud_box` trong `cafe_main_controller.gd`, `cafe_state.gd`) & Flutter (`CafeRpgBattleAndTeamPvpDialog` trong `cafe_in_game_overlays.dart`). Luồng đầy đủ: **Chọn Môn/Boss → Tạo phòng / Mời tổ đội (`#RAID-XXXX`, 1–4 người) → Sẵn sàng (`Ready`) → Vào Màn chiến đấu chính thức** với Thanh HP Boss, Thanh HP & MP từng thành viên, Bộ đếm `Combo`, Đòn Chí Mạng `CRIT 1.5x` (giải đúng & nhanh `<= 18s`), Tuyệt kỹ Tổ Đội `100 MP` (`2.0x` + hồi HP), và Boss Phản đòn trừ HP toàn đội & reset `Combo` khi trả lời sai.
  2. **Chế độ Thách Thức Đối Kháng & Đấu Nhóm (`1v1 / 2v2 / 3v3` Giao hữu thời gian thực):** Bổ sung `/v1/rpg/team-pvp/matches/*` & Đài Thách Thức trên Godot 4.3 / Flutter cho phép 2 đội (`Đội Đỏ · Alpha` vs `Đội Xanh · Omega`) giải chung một bộ đề QĐ 764 thời gian thực, tính tổng `accuracyScore + speedBonusScore` (chỉ cộng thưởng tốc độ khi làm đúng) để chốt đội thắng + `MVP` và chia thưởng `EXP + Xu + Vật phẩm Quán`.
  3. **Hệ thống Tính Cách NPC Sống Động (`Persona Engine`):** Xây dựng `services/api/app/services/npc_persona_engine.py` và nối vào `cafe_npc_catalog.py`, `npc_dialogue_enhancer.py`, `gemini_service.py`, `boss_arena_service.py`, Godot 4.3, Flutter & `portal.js` với 4 nhóm tính cách (`CHEERFUL_ENTHUSIAST`, `GRUFF_WARMHEART`, `CALM_SCHOLAR`, `STRICT_MASTER`) biến thiên linh hoạt theo 4 ngữ cảnh (`thắng chuỗi dài`, `làm sai liên tục`, `nghỉ học nhiều ngày`, `vừa đánh bại Boss khó`).
- **Kết quả kiểm thử (`05/12/2026`, Windows 11 / Python 3.13 / Flutter / Godot 4.3 / JDK 21):**
  - `pytest` (`test_t135`, `test_t136`, `test_t137`, `test_t138` + `test_cafe_npc_gemini.py`): **`31 passed`**.
  - Live Gemini 3 Flash probe (`bao-thach-thuc`, `justDefeatedBossLevel=5`): **`MODEL=gemini-3-flash-preview`, `FALLBACK=False`**.
  - `flutter analyze --no-pub`: **`0 issues`** · `flutter test --no-pub test/t138_rpg_battle_team_pvp_and_persona_test.dart`: **`2/2 PASS`**.
  - `node --check services/api/app/web/portal.js`: **`OK`**.
  - `python scripts/build_godot_cafe.py`: **`GODOT_HEADLESS_TEST_PASS`** + WebGL2 **`43.17 MB`** + 4 ảnh OpenGL 3.3 (`t138_01..04.png`).
  - `.\gradlew.bat :app:testDebugUnitTest --no-daemon`: **`BUILD SUCCESSFUL`**.
  - `dist/apk/mindclock-release.apk`: **`89,070,602` bytes (`84.9 MB`)**, SHA256 **`66648DEBF714B58F11A578D568092D56E433EF582557E7655DF6ED65236B1250`**.
- **Rủi ro / Giới hạn trung thực:**
  - `RPG_BATTLE_HUB` hiện lưu phòng Raid / Team PvP in-memory cho 1 tiến trình worker API (đủ cho single-instance Docker hiện tại; nếu scale nhiều worker Uvicorn song song về sau cần chuyển state phòng sang Redis).
  - Cần `git pull` & restart container `api` trên VPS `api.ieltsoasis.site` để kích hoạt các route `/v1/rpg/*` và `/v1/cafe/npc/persona-greeting` trên domain thật.
- **Git đồng bộ:** Nhánh `main`, commit chính `247079c` đã push và xác minh trên `origin/main`.
- **Điểm tiếp tục chính xác:** Kéo commit `T138` lên VPS `api.ieltsoasis.site`, restart container `api` và nghiệm thu trực tuyến ghép phòng Tổ đội `#RAID-XXXX` / Đấu Nhóm `2v2` giữa nhiều thiết bị Android cài `dist/apk/mindclock-release.apk`.
