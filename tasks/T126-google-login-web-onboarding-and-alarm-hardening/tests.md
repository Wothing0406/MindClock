# Tests & Verification Mapping (T126)

| AC | TC | Phạm vi kiểm tra | Trạng thái |
|---|---|---|---|
| AC1 | TC1 | Web `?v=t126`: `/v1/auth/{register,login,google}` trả `isNewUser`, `index.html`/`portal.js` có `#onboarding-dialog` 3 bước + `#btn-open-onboarding`, preload `/v1/auth/providers` | PASS (`node --check` + `pytest`: `21 passed, 1 skipped`) |
| AC2 | TC2 | `FirebaseAuthGateway.fetchGoogleWebClientId`, `PersonalFlowViewModel.signInWithGoogle` truyền `serverClientId` qua `com.mindclock.app/google_auth`, `AccountAuthCard` có `account-card-google-btn`, `WelcomeScreen`/`AuthScreen` có nút vào nhanh | PASS (`t115_real_email_and_google_login_test.dart` + `:app:compileDebugKotlin`) |
| AC3 | TC3 | JUnit Kotlin `AlarmVolumeAndKeyGuardTest`: `computeMinimumSafeAlarmVolume` đảm bảo `>= 70%` `STREAM_ALARM` + khôi phục & `shouldConsumeHardKeyWhileRinging` lọc phím cứng `VOLUME_*` / `BACK` (giữ `Dừng khẩn cấp`) | PASS (`.\gradlew.bat :app:testDebugUnitTest` — `BUILD SUCCESSFUL`) |
| AC4 | TC4 | Mặc định `ThemeMode.light` (`darkThemeEnabled=false`), `ArenaScreen` bọc `Scaffold` + `CombatCatalog` dùng `assets/cafe_v2/`, `CafeHubScreen` + `CafeLandscapeGameScreen` xoay ngang 16:9 + Barista Order + Boss Arena, `MeGuestScreen` Facebook Profile + `AppSettingsScreen` tách riêng không tràn `320dp`/`200%` | PASS (`flutter analyze --no-pub`: `0 issues`; 15 suite `flutter test --no-pub`: `47 passed`) |
| AC5 | TC5 | `check_docs_links.py`, `check_task_records.py`, `flutter build apk --release --no-pub --dart-define=MINDCLOCK_API_BASE_URL=https://api.ieltsoasis.site` | PASS (`app-release.apk`: `71,546,427` bytes / `68.2MB`, SHA256 `84F64AF389CDB299D2EDF231C738B874DA6CB8F1BD7E4F69409051EFE7A4AC1E`) |

## Nhật ký chạy lệnh (`2026-12-04`, Windows 11)

1. `node --check services/api/app/web/portal.js` -> PASS (exit 0).
2. `services/api/.venv/Scripts/python.exe -m pytest -q services/api/tests/test_t109_web_portal_and_auth_sync.py services/api/tests/test_t115_real_email_and_google_auth.py services/api/tests/test_t085_profile_showcase_and_stamps.py services/api/tests/test_t088_weekly_leaderboard_and_rank_tiers.py services/api/tests/test_cafe_npc_gemini.py` -> **21 passed, 1 skipped**.
3. `Push-Location app; flutter analyze --no-pub ...` (23 file) -> **No issues found!**
4. `Push-Location app; flutter test --no-pub` (Batch 1: `t102`, `t096`, `t078`, `t085`, `t112`, `t115`, `account_sync_and_delete_test` -> **+21 passed**; Batch 2: `t064`, `t082`, `t105`, `t101`, `solo_arena_widget_test`, `arena_pvp_and_sprites_test`, `auth_onboarding_flow_test`, `guest_flow_widget_test` -> **+26 passed**; tổng **47 passed**).
5. `Push-Location app/android; .\gradlew.bat :app:testDebugUnitTest --console=plain` -> **BUILD SUCCESSFUL** (`75 actionable tasks: 75 executed`).
6. `Push-Location app; flutter build apk --release --no-pub --dart-define=MINDCLOCK_API_BASE_URL=https://api.ieltsoasis.site` -> `app/build/app/outputs/flutter-apk/app-release.apk` + copy sang `dist/apk/mindclock-release.apk` (`71,546,427` bytes, SHA256 `84F64AF389CDB299D2EDF231C738B874DA6CB8F1BD7E4F69409051EFE7A4AC1E`).
