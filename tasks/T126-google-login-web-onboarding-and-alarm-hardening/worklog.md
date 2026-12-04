# Worklog T126

## 2026-12-04 — Root-Cause & Triển khai T126

1. **Google Login Web & Android + Web Onboarding Setup:**
   - **Root cause:** Trên Android, `MainActivity.kt` chưa đăng ký `MethodChannel("com.mindclock.app/google_auth")` nên bấm nút Google ném `MissingPluginException`; đồng thời `google-services.json` hiện có `oauth_client: []`. Trên Web, `/v1/auth/providers` chưa preload sớm và chưa có Wizard setup môn/lớp sau đăng ký hoặc Google user mới.
   - **Fix:** Thêm `isNewUser` ở `/v1/auth/register`, `/v1/auth/login`, `/v1/auth/google`; thêm `preloadAuthProviders` + Wizard 3 bước `#onboarding-dialog` trên Web (`?v=t126`); cài `GoogleAuthBridgeHandler.kt` qua Android Credential Manager (`androidx.credentials` + `googleid`), truyền động `serverClientId` từ `/v1/auth/providers`, thêm nút Google trên `AccountAuthCard` và nút `Vào dùng ngay` 1 chạm trên `WelcomeScreen` / `AuthScreen`.
2. **Bảo vệ Chuông Màn Hình Khóa Android:**
   - **Root cause:** Nếu học sinh để âm lượng kênh `STREAM_ALARM` thấp hoặc vô tình bấm nhầm nút Volume/Back lúc ngái ngủ trên màn khóa, chuông có thể nhỏ hoặc thoát UI.
   - **Fix:** Bổ sung `computeMinimumSafeAlarmVolume` (`>= 70%` `maxVolume`), `AudioFocusRequest` (`USAGE_ALARM`), khôi phục mức âm lượng gốc khi tắt chuông trong `AlarmRingService.kt`, và chặn phím cứng `VOLUME_*` / `BACK` trong `AlarmRingActivity.kt` (giữ nguyên nút `Dừng khẩn cấp` 1 chạm theo `AGENTS.md §3`).
3. **Giao diện Sáng ấm, Đấu trường, Game 2D Mobile 16:9 & Tách Profile / Menu kiểu Facebook:**
   - **Root cause:** `MaterialApp` thiếu `themeMode: ThemeMode.light` nên điện thoại bật Dark Mode làm toàn bộ App đổi màu tối `#101A30`; `ArenaScreen` thiếu `Scaffold` gây gạch chân vàng kép và `CombatCatalog` trỏ đường dẫn cũ `assets/game/...` đã gỡ khỏi `pubspec.yaml`; `CafeHubScreen` chứa nhiều thẻ form app cũ; `MeGuestScreen` gộp chung hồ sơ học sinh với cài đặt kỹ thuật.
   - **Fix:** Mặc định `ThemeMode.light` (`darkThemeEnabled: false`), bọc `Scaffold` cho `ArenaScreen` + trỏ `CombatCatalog` sang `assets/cafe_v2/...` (giữ nguyên 100% asset trong repo), nâng cấp `CafeHubScreen` + `CafeLandscapeGameScreen` + `CafePlayableStageCard` + `cafe_in_game_overlays.dart` thành Game 2D Màn Ngang 16:9 đồng bộ Web, và tách sạch `MeGuestScreen` (Facebook Profile) khỏi `AppSettingsScreen` (`Menu & Cài đặt` gập/mở).
4. **Xử lý lỗi trong quá trình kiểm thử:**
   - Xử lý tràn layout ở `320dp` + `TextScaler.linear(2.0)` trên `MeGuestScreen` & `CafeHubScreen` bằng `Wrap` và `LayoutBuilder`.
   - Đổi `Container(decoration: ...)` bọc `ListTile` sang `Material(shape: ...)` trên `AppSettingsScreen` để giữ hiệu ứng splash của Flutter.
   - Bọc `HttpServer.bind` trong `tester.runAsync` ở `t115_real_email_and_google_login_test.dart`.
   - Dừng Gradle daemon cũ giữ khóa NTFS trên `.local-sdk/flutter/packages/flutter_tools/gradle/build` và chạy với `kotlin.compiler.execution.strategy=in-process`.
