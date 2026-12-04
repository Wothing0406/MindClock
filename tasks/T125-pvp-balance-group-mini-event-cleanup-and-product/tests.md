# Tests & Verification Mapping (T125)

| AC | TC | Phạm vi kiểm tra | Trạng thái |
|---|---|---|---|
| AC1 | TC1 | `portal.js` sạch dead listeners + không còn `resolveBossAttempt(true)` ở phím/nút skill; Flutter NPC `idle-0..3` | PASS (`test_t109_web_portal_and_auth_sync.py`, `node --check`) |
| AC2 | TC2 | `BotDifficulty.caoThu` (`92%`) + `enableBalancedCounter` (`solo_arena_engine_test.dart`), Web `#boss-difficulty-select` + `Qi` + 3 skill | PASS (`solo_arena_engine_test.dart`, `test_t109`) |
| AC3 | TC3 | Mini-Event Phòng Nhóm Web (`#btn-group-event`, `#group-event-dialog`) & Flutter (`cafe-group-mini-event-btn`) không phạt khi thoát | PASS (`t105_lobby_roster_cafe_assets_and_combat_fx_test.dart` TC-06, `test_t109`) |
| AC4 | TC4 | `node --check`, `pytest`, `flutter analyze`, `flutter test`, `check_docs_links.py`, `check_task_records.py`, `flutter build apk --release` | PASS (chi tiết bên dưới) |

## Nhật ký chạy lệnh

- `node --check services/api/app/web/portal.js` -> PASS (`exit 0`, `04/12/2026`).
- `services/api/.venv/Scripts/python.exe -m pytest -q services/api/tests/test_t109_web_portal_and_auth_sync.py services/api/tests/test_combat_engine.py services/api/tests/test_pvp_matchmaking.py services/api/tests/test_t115_real_email_and_google_auth.py services/api/tests/test_t088_release_gates.py` -> **21 passed, 1 skipped** (`17.83s`; sẽ chạy lại sau edit CSS nhỏ).
- `flutter analyze --no-pub lib/domain/game/solo_combat_engine.dart lib/ui/features/cafe/views/cafe_playable_canvas.dart test/solo_arena_engine_test.dart test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart` -> **No issues found!** (`2.2s`).
- `flutter test --no-pub` trên 17 suite Arena/PvP/Cafe/Auth -> **70 tests passed, 0 failed** (`32s`).
- `flutter build apk --release --no-pub --dart-define=MINDCLOCK_API_BASE_URL=https://api.ieltsoasis.site` -> **PASS (`222.0s`)**, tạo file `app/build/app/outputs/flutter-apk/app-release.apk` (`71,018,886` bytes / `67.7MB`, SHA256 `AC04E8392823B0CE60AAC01D3EF87FAFFC80D2ABC59844A2F8DA068B3408CA20`).
- Docker / Live host check (`04/12/2026`): `docker info` trả exit `1` (Docker Desktop đang tắt trên host Windows -> `https://api.ieltsoasis.site/product` trả HTTP `530`).
