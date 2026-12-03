# Tests & Verification Mapping (T119)

| AC | TC | Phạm vi kiểm tra | Trạng thái |
|---|---|---|---|
| AC1 | TC1 | `app/assets/cafe_v2/ui/*.png` (4 khung: `menu-order-board-frame`, `dialogue-box-frame`, `boss-hud-frame`, `order-card-frame`, `105KB–137KB`) + nâng cấp `assets/cafe_v2/ui/{dialogue_runtime,runtime}` | Pass |
| AC2 | TC2 | Toàn bộ `32` item trong `app/assets/cafe_v2/items/` (`16` cũ + `16` mới `31KB–54KB`, `192x192` RGBA) không còn placeholder | Pass |
| AC3 | TC3 | Toàn bộ `6` huy hiệu trong `app/assets/cafe_v2/badges/` (`43KB–57KB`, `192x192` RGBA) thay thế placeholder `313B–349B` | Pass |
| AC4 | TC4 | `services/api/.venv/Scripts/python.exe -m pytest -q services/api/tests/test_t109_web_portal_and_auth_sync.py ...` kiểm tra `/cafe-assets/ui/*`, `/cafe-assets/badges/*`, `/cafe-assets/items/*`, `#order-menu-board-frame`, `data-shop-tab="order"` | Pass (`13 passed, 1 warning`) |
| AC4 | TC5 | `flutter analyze --no-pub` + `flutter test --no-pub test/t076_mvp_hub_and_backend_auth_test.dart test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart test/t108_cafe_friend_room_and_asset_cache_test.dart test/t112_profile_title_customization_test.dart test/t115_real_email_and_google_login_test.dart` | Pass (`0 issues`, `15/15 PASS`) |
| AC5 | TC6 | Live check `https://api.ieltsoasis.site` (27 URLs: `/`, 4 UI frames, 16 items mới, 6 badges `?v=t119`) & `check_docs_links.py` + `check_task_records.py` | Pass (`ALL_27_LIVE_URLS_PASS`) |

## Nhật ký chạy lệnh
- **2026-12-04 (Windows local):**
  - `python scripts/slice_t119_cafe_assets.py --preview ...` → `Sliced 26 RGBA assets (min size: 31224 bytes)`; kiểm tra visual `t119_preview.png` trên nền `#101A30`: sạch nền, giữ chi tiết sữa đặc/cánh đồng hồ/trang sách.
  - `node --check services/api/app/web/portal.js` → exit code `0`.
  - `services/api/.venv/Scripts/python.exe -m pytest -q services/api/tests/test_t109_web_portal_and_auth_sync.py services/api/tests/test_t115_real_email_and_google_auth.py services/api/tests/test_t085_profile_showcase_and_weekly_leaderboard.py services/api/tests/test_t088_release_gates.py services/api/tests/test_cafe_npc_gemini.py` → `13 passed, 1 warning in 21.33s`.
  - `flutter analyze --no-pub` → `No issues found! (ran in 5.3s)`.
  - `flutter test --no-pub test/t076_mvp_hub_and_backend_auth_test.dart test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart test/t108_cafe_friend_room_and_asset_cache_test.dart test/t112_profile_title_customization_test.dart test/t115_real_email_and_google_login_test.dart` → `00:12 +15: All tests passed!`.
  - `docker compose up -d --build api` + Python urllib verify trên `https://api.ieltsoasis.site` (27 endpoints) → `ALL_27_LIVE_URLS_PASS`.
