# Handoff T126

- **Trạng thái:** `done`
- **Tóm tắt thay đổi:**
  - **Google Login (Web & Android) + Web Onboarding 3 bước:** Thêm `isNewUser` ở `/v1/auth/{register,login,google}`, preload `/v1/auth/providers` và Wizard 3 bước `#onboarding-dialog` (`?v=t126`) trên Web; cài `GoogleAuthBridgeHandler.kt` (`MethodChannel("com.mindclock.app/google_auth")`) qua Android Credential Manager (`androidx.credentials` + `googleid`), tự đọc `serverClientId` từ `/v1/auth/providers`, thêm nút Google trên `AccountAuthCard` và nút `Vào dùng ngay` 1 chạm trên `WelcomeScreen` / `AuthScreen`.
  - **Bảo vệ Chuông Báo thức Màn khóa Android:** Nâng `AudioManager.STREAM_ALARM` tối thiểu `>= 70%` `maxVolume` (`computeMinimumSafeAlarmVolume`), xin `AudioFocusRequest` (`USAGE_ALARM`), khôi phục mức âm lượng gốc khi dừng chuông, và khóa phím cứng `VOLUME_*` / `BACK` khi đang reo ở màn khóa (giữ nguyên nút `Dừng khẩn cấp` 1 chạm theo `AGENTS.md §3`).
  - **Giao diện Sáng ấm, sửa Đấu trường, Game 2D Mobile 16:9 & tách Profile / Menu kiểu Facebook:** Mặc định `ThemeMode.light` (`darkThemeEnabled: false`); bọc `ArenaScreen` trong `Scaffold` và chuyển `CombatCatalog` sang sprite/map `assets/cafe_v2/` (giữ nguyên 100% asset); nâng cấp `CafeHubScreen` + `CafeLandscapeGameScreen` + `CafePlayableStageCard` + `cafe_in_game_overlays.dart` thành Game 2D Màn Ngang 16:9 đồng bộ Web; tách sạch `MeGuestScreen` (Facebook Profile học sinh) khỏi `AppSettingsScreen` (`Menu & Cài đặt` gập/mở riêng).
- **Test đã chạy (`2026-12-04`, Windows 11):**
  - `node --check services/api/app/web/portal.js` -> PASS.
  - `pytest -q` (`test_t109`, `test_t115`, `test_t085`, `test_t088`, `test_cafe_npc_gemini`) -> **21 passed, 1 skipped**.
  - `flutter analyze --no-pub` (23 file) -> **0 issues**.
  - `flutter test --no-pub` (15 suite: `t102`, `t096`, `t078`, `t085`, `t112`, `t115`, `account_sync_and_delete_test`, `t064`, `t082`, `t105`, `t101`, `solo_arena_widget_test`, `arena_pvp_and_sprites_test`, `auth_onboarding_flow_test`, `guest_flow_widget_test`) -> **47 passed**.
  - `.\gradlew.bat :app:testDebugUnitTest` -> **BUILD SUCCESSFUL** (`75 actionable tasks`).
  - `flutter build apk --release --no-pub --dart-define=MINDCLOCK_API_BASE_URL=https://api.ieltsoasis.site` -> `app/build/app/outputs/flutter-apk/app-release.apk` (`71,546,427` bytes / `68.2MB`, SHA256 `84F64AF389CDB299D2EDF231C738B874DA6CB8F1BD7E4F69409051EFE7A4AC1E`).
- **Rủi ro & Lưu ý triển khai thật:**
  - Để Google Play Services cấp Google ID Token trên máy Android thật, cần thêm **Android OAuth Client** trong Firebase / Google Cloud Console (`package = com.mindclock.app`, SHA-1 `FD:7C:A4:64:73:9F:AE:28:21:09:25:24:45:3E:D8:B4:FE:20:3C:94`, SHA-256 `E4:AE:51:EB:2E:E9:70:A0:04:CA:B6:4A:08:4F:CA:76:18:6C:A2:2B:95:2A:BA:EB:70:BF:E6:9D:F1:C6:04:F7`).
  - Cần cài `app-release.apk` lên điện thoại Android vật lý để kiểm tra trực tiếp chuông màn hình khóa OEM (Xiaomi/Samsung/Oppo) và bật lại Docker Desktop trên host khi cần cập nhật live `https://api.ieltsoasis.site`.
- **Điểm tiếp tục chính xác:**
  1. Cài `app/build/app/outputs/flutter-apk/app-release.apk` (hoặc `dist/apk/mindclock-release.apk`) lên máy Android thật để trải nghiệm Game 2D màn ngang 16:9, Profile/Menu mới và chuông màn khóa.
  2. Thêm SHA-1 `FD:7C:A4:64:73:9F:AE:28:21:09:25:24:45:3E:D8:B4:FE:20:3C:94` vào Firebase Console project `mindclock` và khởi động Docker Desktop (`docker compose up -d --build api`) để đẩy Web `?v=t126` + APK mới lên `https://api.ieltsoasis.site`.
- **Git / Remote:** Đã commit & push lên `origin/main` (commit code `1aa995c`).
