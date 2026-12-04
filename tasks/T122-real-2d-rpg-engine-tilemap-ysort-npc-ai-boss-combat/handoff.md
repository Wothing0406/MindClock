# Handoff T122

- **Trạng thái:** `verifying` (code + unit/widget tests đã đạt; còn bước bật Docker Desktop rebuild container & verify live `https://api.ieltsoasis.site`).
- **Tóm tắt thay đổi:**
  - `app/assets/cafe_v2/props/*.png` + `app/pubspec.yaml`: đóng gói đủ 8 prop tiền cảnh RGBA (`chalkboard-parabola`, `espresso-machine`, `monstera-pot`, `oak-bookshelf`, `retro-jukebox`, `rolling-whiteboard`, `round-study-table`, `sunlit-window`).
  - Web [`services/api/app/web/index.html`](../../services/api/app/web/index.html), [`portal.css`](../../services/api/app/web/portal.css), [`portal.js`](../../services/api/app/web/portal.js) (`?v=t122`): mở rộng Fullscreen RPG Viewport + In-Canvas HUD (`#canvas-rpg-hud`, `#btn-cam-toggle`, `#btn-fullscreen-game`), Y-sort tiền cảnh `MAP_PROPS` + ly/bánh order trên bàn khi ngồi (`servedDrinkId`), vật lý gia tốc `vx/vy` + Follow-Cam `1.22x`, lưới A\* `findPathAStar`, NPC 4-state FSM `updateNpcAi`, và Boss `hazardZones` né đòn tích `+5 ATK` + Hit-Stop `65ms` + Boss White Hit-Flash.
  - Flutter [`app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`](../../app/lib/ui/features/cafe/views/cafe_playable_canvas.dart): đưa bản đồ về 100% opacity, ẩn debug grid/hitbox mặc định khi không bật debug, khóa `cafe-collision-status` & `cafe-toggle-hitboxes` sau `if (kDebugMode)` và bổ sung `_buildYSortedStageLayers` xếp lớp 8 prop tiền cảnh cùng NPC & người chơi.
  - Tests [`services/api/tests/test_t109_web_portal_and_auth_sync.py`](../../services/api/tests/test_t109_web_portal_and_auth_sync.py) và [`app/test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`](../../app/test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart).
- **Cách kiểm tra & Kết quả (`2026-12-04`):**
  - `node --check services/api/app/web/portal.js`: **PASS**.
  - `services/api/.venv/Scripts/python.exe -m pytest -q ...` (`test_t109`, `test_t115`, `test_t085`, `test_t088`, `test_cafe_npc_gemini`): **13 passed**.
  - `flutter analyze --no-pub ...`: **0 issues**.
  - `flutter test --no-pub` (13 suite Cafe & Arena): **50 passed, 0 failed**.
  - `docker compose up -d --build api`: chưa chạy được do `dockerDesktopLinuxEngine` đang tắt (`https://api.ieltsoasis.site` trả `530`).
- **Git & Remote:** Commit `c02cef4` (`main` -> `origin/main` verified `c02cef4cb2059832613f9562afc7e0f6a92b2706`).
- **Điểm tiếp tục chính xác:** Bật Docker Desktop trên máy host rồi chạy `Push-Location services/api; docker compose up -d --build api` và kiểm tra live `https://api.ieltsoasis.site/` (`?v=t122`, `/cafe-assets/props/*.png`) để chốt `done` cho `T122`.
