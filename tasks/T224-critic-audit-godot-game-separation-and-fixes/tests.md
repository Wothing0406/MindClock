# Tests — T224

| TC | Mô tả | Kết quả |
|---|---|---|
| TC-1 | `services/ios_web_api/tests/test_t224_ws_and_antibypass.py` + `test_t223_game_ai_leaderboards.py`: WS reject `4401`, double-submit lock, rapid-guess `<1800ms` guard | PASS (`3 passed in 4.39s`) |
| TC-2 | `services/api/tests/test_t172_curriculum_17k_grading_and_gmail.py` + `test_t191_force_update_backup_and_daily_pick.py` (SQLite override) | PASS (`7 passed, 1 warning in 12.04s`) |
| TC-3 | `sw.js`: `safeCacheMatch` & `offlineResponse` (`mindclock-ios-shell-v24`), header `Cache-Control: no-store` | PASS (origin `18088` HTTP 200, verified `no-store` & `v24`) |
| TC-4 | Godot 4.3 headless (`res://tests/test_runner.tscn`) + WebGL2 export + `.gz` + sync Android assets | PASS (`GODOT_HEADLESS_TEST_PASS coins=51 practiced=9 room=MC-8899 zone=cafe-main hero=gia-huy`) |
| TC-5 | Web PWA (`apps/ios-pwa`): `tsc --noEmit`, `vitest run`, `npm run build` | PASS (`TSC=0 VITEST=0 BUILD=0`, 20/20 files, 67/67 tests) |
| TC-6 | Android Flutter (`app/`): `flutter analyze`, widget tests, Release APK `0.5.1+8` | PASS (`No issues found!`, `7/7 passed`, APK `95894314` bytes) |
| TC-7 | Chrome CDP (`1280x800` & `390x844`): `.team/t224_cdp_audit.json` + 5 ảnh `.team/screenshots/after_t224_*.png` | PASS (`consoleErrors: []`, `swErrors: []`, `ws403: []`, `http405: []`, `overflowX: false`, `bannedHit: null`, `selects: 0`, `hasDashboardBloat: false`) |
| TC-8 | Live VPS `dell` (`mindclock.online` & origin `18088`/`18010`) | PASS (external `/api/v1/app-version` 200 `2027.01.03-t224` `0.5.1+8`, `/download/mindclock-android.apk` 200 `95894314` B; origin `/godot-cafe/index.html` 200, `/sw.js` 200 `v24`, `ws://.../ws/realtime` `WS_CLOSE 4401 AUTH_REQUIRED`) |
