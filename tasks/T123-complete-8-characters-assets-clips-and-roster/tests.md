# Tests & Verification Mapping (T123)

| AC | TC | Phạm vi kiểm tra | Trạng thái |
|---|---|---|---|
| AC1 | TC1 | Đủ 128 PNG `idle-0..3/walk-0..3/sit-0..1/talk-0..1/cast-0..1/cheer-0..1` (`> 2KB`) + `build_animation_clips.py` & `export_engine.py` cho 8 nhân vật + `manifest.json` | PASS (`scripts/build_t123_char_bundles.py`, `clips: 6, frames: 16, warnings: 0`) |
| AC2 | TC2 | Web `#hero-picker-strip`/`#select-hero` & Flutter `CafePlayableRoster.playableCharacters` đủ 14 nhân vật | PASS (`pytest` & `flutter test` `t105`) |
| AC3 | TC3 | Web `MAPS` (8 NPC không trùng collider) + `talk-0..1` khi đối thoại + `renderNpcRoleplayActions` cho 8 NPC | PASS (`node --check`, `AUDIT ERRORS: 0`, `pytest`) |
| AC4 | TC4 | `pytest` (`test_t109`), `flutter analyze --no-pub`, `flutter test --no-pub` (13 suite Cafe/Arena), `check_docs_links.py`, `check_task_records.py` | PASS (`pytest` `13 passed`, `flutter analyze` `0 issues`, `flutter test` `+50`) |

## Nhật ký chạy lệnh
- `python scripts/build_t123_char_bundles.py` → **PASS** (exit 0; dựng đủ `frames_src`, `approved/master_rgba.png`, `animations`, `engine_export` Aseprite/Godot cho cả 8 nhân vật & cập nhật `assets/cafe_v2/manifest.json`).
- `node --check services/api/app/web/portal.js` & collider audit trên `MAPS` → **PASS** (`AUDIT ERRORS: 0`).
- `services/api/.venv/Scripts/python.exe -m pytest -q services/api/tests/test_t109_web_portal_and_auth_sync.py services/api/tests/test_t115_real_email_and_google_auth.py services/api/tests/test_t085_profile_showcase_and_weekly_leaderboard.py services/api/tests/test_t088_release_gates.py services/api/tests/test_cafe_npc_gemini.py` → **`13 passed, 1 warning in 30.61s`** (gồm đủ 128 URL `8 x 16` frame trả `200 OK > 2KB`).
- `flutter analyze --no-pub lib/domain/cafe/cafe_playable_roster.dart test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart` → **No issues found! (ran in 3.3s)**.
- `flutter test --no-pub` trên 13 suite Cafe & Arena (`t097`, `t099`, `t100`, `t101`, `t102`, `t103`, `t105`, `t108`, `t112`, `t115`, `arena_pvp_and_sprites`, `solo_arena_engine`, `solo_arena_widget`) → **`+50: All tests passed!`** (`0` fail, `0` skip).
