# Tests & Verification Mapping (T124)

| AC | TC | Phạm vi kiểm tra | Trạng thái |
|---|---|---|---|
| AC1 | TC1 | `app/assets/cafe_v2/clocks/{alarm_teal,pomodoro_rose,deep_gold}/*.png` (`12` PNG RGBA `96x96`) & HTTP `200 OK` | PASS (`pytest` & `t105`) |
| AC2 | TC2 | Web `#room-entry-dialog` + chat hỏi trước & Flutter `_showStudyRoomSetupSheet` mở trước khi vào `solo-study-room`/`group-study-room` | PASS (`pytest` & `t105` TC-05) |
| AC3 | TC3 | Web `#inroom-clock-widget` + desk clock sprite trên Canvas & Flutter `cafe-inroom-clock-bar` + đồng hồ trên bàn | PASS (`pytest` & `t105` TC-05) |
| AC4 | TC4 | `node --check`, `pytest` (`test_t109`), `flutter analyze --no-pub`, `flutter test --no-pub` (13 suite Cafe/Arena), `check_docs_links.py`, `check_task_records.py` | PASS (`pytest` 13 passed, `flutter analyze` 0 issues, `flutter test` +51 passed) |

## Nhật ký chạy lệnh
- `node --check services/api/app/web/portal.js` → **PASS** (exit 0).
- `services/api/.venv/Scripts/python.exe -m pytest -q services/api/tests/test_t109_web_portal_and_auth_sync.py services/api/tests/test_t115_real_email_and_google_auth.py services/api/tests/test_t085_profile_showcase_and_weekly_leaderboard.py services/api/tests/test_t088_release_gates.py services/api/tests/test_cafe_npc_gemini.py` → **`13 passed, 1 warning in 20.71s`** (bao gồm 12 frame `/cafe-assets/clocks/...` trả `200 OK`).
- `flutter analyze --no-pub lib/ui/features/cafe/views/cafe_playable_canvas.dart test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart` → **No issues found! (ran in 3.1s)**.
- `flutter test --no-pub` trên 13 suite Cafe & Arena (`t097`, `t099`, `t100`, `t101`, `t102`, `t103`, `t105` gồm `TC-05`, `t108`, `t112`, `t115`, `arena_pvp_and_sprites`, `solo_arena_engine`, `solo_arena_widget`) → **`+51: All tests passed!`** (`0` fail, `0` skip).
