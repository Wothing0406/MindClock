# Tests & Verification Mapping (T120)

| AC | TC | Phạm vi kiểm tra | Trạng thái |
|---|---|---|---|
| AC1 | TC1 | 4 PNG mới dưới `app/assets/cafe_v2/ui/` (`victory-banner-frame` `158KB`, `stage-clear-frame` `214KB`, `defeat-banner-frame` `174KB`, `match-vs-crest` `83KB`) sạch nền RGBA | Pass |
| AC2 | TC2 | Web HTML/JS chứa Boot Splash (`#stage-boot-overlay`), VS Match Loading (`#vs-loading-card`), real asset preloader (`runEngineBootSequence`) | Pass |
| AC3 | TC3 | Web `SUBJECT_BOSS_POOLS`/`pickBossForSubject` & Flutter `CafePlayableRoster.bossForSubject`/`mentorForSubject` trả Boss khớp môn | Pass |
| AC4 | TC4 | Web `#stage-result-overlay` (`showStageResult`) & Flutter `ArenaScreen` summary banner + `arena-next-stage` chạy sạch | Pass |
| AC5 | TC5 | `pytest` (`13 passed`), `flutter analyze` (`0 issues`), `flutter test` 14 suite (`45/45 PASS`), live HTTPS `LIVE_T120_OK`, `check_docs_links.py`, `check_task_records.py` | Pass |

## Nhật ký chạy lệnh
- **2026-12-04 (Windows local):**
  - `python scripts/slice_t119_cafe_assets.py --preview ...` → `Sliced 30 RGBA assets (min size: 31224 bytes)`; preview `t120_preview.png` sạch nền trên `#101A30`.
  - `node --check services/api/app/web/portal.js` → OK.
  - `services/api/.venv/Scripts/python.exe -m pytest -q services/api/tests/test_t109_web_portal_and_auth_sync.py services/api/tests/test_t115_real_email_and_google_auth.py services/api/tests/test_t085_profile_showcase_and_weekly_leaderboard.py services/api/tests/test_t088_release_gates.py services/api/tests/test_cafe_npc_gemini.py` → `13 passed, 1 warning in 22.03s`.
  - `docker compose up -d --build api` + Python urllib verify live `https://api.ieltsoasis.site` (7 endpoint `/`, `portal.js?v=t120`, `portal.css?v=t120`, 4 UI frames mới) → `LIVE_T120_OK`.
  - `flutter analyze --no-pub` → `No issues found! (ran in 3.4s)`.
  - `flutter test --no-pub test/t076_mvp_hub_and_backend_auth_test.dart test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart test/t108_cafe_friend_room_and_asset_cache_test.dart test/t112_profile_title_customization_test.dart test/t115_real_email_and_google_login_test.dart` + 9 `*arena*.dart` tests → `00:26 +45: All tests passed!`.
