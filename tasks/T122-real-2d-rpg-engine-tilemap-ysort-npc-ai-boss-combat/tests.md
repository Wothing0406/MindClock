# Tests & Verification Mapping (T122)

| AC | TC | Phạm vi kiểm tra | Trạng thái |
|---|---|---|---|
| AC1 | TC1 | `app/assets/cafe_v2/props/*.png` (8 file `> 2KB`), Web `#canvas-rpg-hud`, `#btn-fullscreen-game`, `#btn-cam-toggle` trả `200 OK` | PASS (`pytest` & `t105`) |
| AC2 | TC2 | Web `MAP_PROPS` + `servedDrinkId` rendering & Flutter `_buildYSortedStageLayers` + ẩn `cafe-collision-status` trong release | PASS (`pytest` & `flutter test`) |
| AC3 | TC3 | Web `findPathAStar`, `updateNpcAi`, `screenToWorld` click, Follow-Cam & gia tốc quán tính (`node --check` + `pytest`) | PASS (`node --check` & `pytest`) |
| AC4 | TC4 | Web `hazardZones` Boss real-time dodge + Hit-Stop (`hitStopUntil`) + White Hit-Flash (`drawWhiteTintedSprite`) | PASS (`node --check` & `pytest`) |
| AC5 | TC5 | Local checks PASS; Docker `api` rebuild & live `https://api.ieltsoasis.site` chặn do Docker Desktop chưa bật (`530`) | PARTIAL (cần bật Docker) |

## Nhật ký chạy lệnh
- `node --check services/api/app/web/portal.js` → **PASS** (exit 0).
- `services/api/.venv/Scripts/python.exe -m pytest -q services/api/tests/test_t109_web_portal_and_auth_sync.py services/api/tests/test_t115_real_email_and_google_auth.py services/api/tests/test_t085_profile_showcase_and_weekly_leaderboard.py services/api/tests/test_t088_release_gates.py services/api/tests/test_cafe_npc_gemini.py` → **`13 passed, 1 warning in 33.32s`**.
- `flutter analyze --no-pub lib/ui/features/cafe/views/cafe_playable_canvas.dart test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart` → **No issues found! (2.8s)**.
- `flutter test --no-pub` trên 13 suite Cafe & Arena (`t097`, `t099`, `t100`, `t101`, `t102`, `t103`, `t105`, `t108`, `t112`, `t115`, `arena_pvp_and_sprites`, `solo_arena_engine`, `solo_arena_widget`) → **`+50: All tests passed!`** (`0` fail, `0` skip).
- `docker compose up -d --build api` → **BLOCKED** (`open //./pipe/dockerDesktopLinuxEngine: The system cannot find the file specified.`); `GET https://api.ieltsoasis.site/` → HTTP **530** do Docker/Tunnel trên máy chưa chạy.
