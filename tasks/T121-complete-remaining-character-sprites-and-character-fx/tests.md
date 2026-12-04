# Tests & Verification Mapping (T121)

| AC | TC | Phạm vi kiểm tra | Trạng thái |
|---|---|---|---|
| AC1 | TC1 | `19/19` thư mục nhân vật trong `app/assets/cafe_v2/characters/` có `>= 16` PNG RGBA và mọi file đều `>= 4,729B` | Pass |
| AC2 | TC2 | `app/assets/cafe_v2/fx/{slash_teal,counter_amber,heal_emerald,victory_burst,focus_halo,walk_dust}/fx-0..3.png` (24 file `>= 4,075B`) | Pass |
| AC3 | TC3 | Web `portal.js` chạy `playFxBurst`, animation NPC/Hero `idle/walk/sit/cast/cheer` & dùng đủ 8 mentor môn mới + Flutter `mentorForSubject` | Pass |
| AC4 | TC4 | `pytest` (`13 passed`), `flutter analyze` (`0 issues`), `flutter test` 14 suite (`45/45 PASS`), live `LIVE_T121_OK (66 URLs verified)` | Pass |

## Nhật ký chạy lệnh
- **2026-12-04 (Windows local):**
  - `python scripts/slice_t121_sprites_and_fx.py --preview ...` → `Sliced 128 character frames (min 6873 B) + 24 FX frames (min 4075 B)`.
  - `node --check services/api/app/web/portal.js` → OK.
  - `services/api/.venv/Scripts/python.exe -m pytest -q services/api/tests/test_t109_web_portal_and_auth_sync.py services/api/tests/test_t115_real_email_and_google_auth.py services/api/tests/test_t085_profile_showcase_and_weekly_leaderboard.py services/api/tests/test_t088_release_gates.py services/api/tests/test_cafe_npc_gemini.py` → `13 passed, 1 warning in 21.40s`.
  - `flutter analyze --no-pub` → `No issues found! (ran in 23.5s)`.
  - `flutter test --no-pub test/t076_mvp_hub_and_backend_auth_test.dart test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart test/t108_cafe_friend_room_and_asset_cache_test.dart test/t112_profile_title_customization_test.dart test/t115_real_email_and_google_login_test.dart` + 9 `*arena*.dart` tests → `00:27 +45: All tests passed!`.
  - `docker compose up -d --build api` + Python urllib verify trên `https://api.ieltsoasis.site` → `LIVE_T121_OK (66 URLs verified)`.
