# T126 — Sửa Google Login (Web & Android), Setup Lộ trình Web, Bảo vệ Chuông Màn Hình Khóa, Game 2D Màn Ngang Mobile & Tách Profile / Menu Cài đặt kiểu Facebook

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Đăng nhập Google đồng bộ Web & Android + Vào thẳng không gây phiền:**
     - **Backend ([`auth.py`](../../services/api/app/routes/auth.py)):** trả cờ `isNewUser` ở `/v1/auth/register`, `/v1/auth/login` và `/v1/auth/google`.
     - **Web ([`index.html`](../../services/api/app/web/index.html), [`portal.js`](../../services/api/app/web/portal.js), [`portal.css`](../../services/api/app/web/portal.css) `?v=t126`):** preload `/v1/auth/providers`, render nút Google GSI chính thức + hướng dẫn rõ khi trình duyệt chặn One-Tap, tự mở Wizard 3 bước `#onboarding-dialog` khi đăng ký/Google mới.
     - **Android + Flutter ([`GoogleAuthBridgeHandler.kt`](../../app/android/app/src/main/kotlin/com/mindclock/app/GoogleAuthBridgeHandler.kt), [`MainActivity.kt`](../../app/android/app/src/main/kotlin/com/mindclock/app/MainActivity.kt), [`firebase_auth_gateway.dart`](../../app/lib/data/services/firebase_auth_gateway.dart), [`personal_flow_view_model.dart`](../../app/lib/ui/features/personal_flow/view_models/personal_flow_view_model.dart), [`account_auth_card.dart`](../../app/lib/ui/features/personal_flow/views/account_auth_card.dart), [`welcome_screen.dart`](../../app/lib/ui/features/guest_shell/views/welcome_screen.dart), [`auth_screen.dart`](../../app/lib/ui/features/guest_shell/views/auth_screen.dart), [`mindclock_shell_screen.dart`](../../app/lib/ui/features/guest_shell/views/mindclock_shell_screen.dart)):** nối thật `MethodChannel("com.mindclock.app/google_auth")` qua Android Credential Manager (`androidx.credentials` + `googleid`), lấy động `googleClientId` qua `/v1/auth/providers`, thêm nút Google vào `AccountAuthCard`, và mở nút 1 chạm `Vào dùng ngay` không chặn người dùng ở màn đăng nhập.
  2. **Bảo vệ Chuông Báo thức Màn hình Khóa Android ([`AlarmRingService.kt`](../../app/android/app/src/main/kotlin/com/mindclock/app/AlarmRingService.kt), [`AlarmRingActivity.kt`](../../app/android/app/src/main/kotlin/com/mindclock/app/AlarmRingActivity.kt)):**
     - Tự động nâng `AudioManager.STREAM_ALARM` lên tối thiểu `70%` `maxVolume` (`computeMinimumSafeAlarmVolume`), xin `AudioFocusRequest` (`USAGE_ALARM`), khôi phục mức cũ khi dừng chuông.
     - Chặn phím cứng `VOLUME_DOWN / VOLUME_UP / VOLUME_MUTE / BACK` và `OnBackInvokedCallback` khi đang reo ở màn hình khóa; giữ nguyên nút `Dừng khẩn cấp` 1 chạm theo `AGENTS.md §3`.
  3. **Khôi phục Giao diện Sáng Ấm Mặc định & Sửa Lỗi UI Đấu trường ([`app.dart`](../../app/lib/app.dart), [`guest_workspace.dart`](../../app/lib/domain/models/guest_workspace.dart), [`arena_screen.dart`](../../app/lib/ui/features/arena/views/arena_screen.dart), [`arena_lobby_panel.dart`](../../app/lib/ui/features/arena/views/arena_lobby_panel.dart), [`combat_catalog.dart`](../../app/lib/domain/game/combat_catalog.dart), [`profile_progress_card.dart`](../../app/lib/ui/features/personal_flow/views/profile_progress_card.dart)):**
     - Mặc định `ThemeMode.light` (`darkThemeEnabled: false`, có tùy chọn bật Chế độ tối trong Cài đặt).
     - Bọc `ArenaScreen` trong `Scaffold` (triệt tiêu hoàn toàn gạch chân vàng kép), đổi toàn bộ đường dẫn `assets/game/...` cũ trong `CombatCatalog` sang sprite/map `assets/cafe_v2/...` thật (hết ô trống `"HÀ"`), ẩn thông báo lỗi tiếng Anh Cloudflare thô khi máy chủ local tắt.
  4. **Engine Game 2D Mobile Xoay Ngang 16:9 Đồng bộ Web & Giữ Nguyên 100% Asset ([`cafe_hub_screen.dart`](../../app/lib/ui/features/cafe/views/cafe_hub_screen.dart), [`cafe_landscape_game_screen.dart`](../../app/lib/ui/features/cafe/views/cafe_landscape_game_screen.dart), [`cafe_playable_canvas.dart`](../../app/lib/ui/features/cafe/views/cafe_playable_canvas.dart), [`cafe_in_game_overlays.dart`](../../app/lib/ui/features/cafe/views/cafe_in_game_overlays.dart)):**
     - Gỡ toàn bộ thẻ form app cũ khỏi `CafeHubScreen`, thay bằng khung HUD RPG Gỗ-Đồng ấm áp, chọn 14 nhân vật, chế độ **Chơi Màn Ngang 16:9 Toàn Màn Hình**, Menu Order Barista (`menu-order-board-frame.png`), Ngồi bàn + ly nước + `focus_halo`, hiệu ứng `walk_dust` / `slash_teal` / `counter_amber` / `heal_emerald` / `victory_burst`, Follow-Cam `1.18x`, NPC AI tuần tra + bong bóng `!`, và Sân Đấu Boss trực quan 10 môn THPT (`match-vs-crest.png`, vòng cảnh báo đỏ trên sàn, `victory-banner-frame.png` 1–3 sao). Không xóa bất kỳ asset nào.
  5. **Tách Bố cục Trang cá nhân Học sinh & Menu Cài đặt Riêng chuẩn Facebook ([`me_guest_screen.dart`](../../app/lib/ui/features/guest_shell/views/me_guest_screen.dart), [`app_settings_screen.dart`](../../app/lib/ui/features/guest_shell/views/app_settings_screen.dart)):**
     - `MeGuestScreen`: Ảnh bìa Quán Cafe + Avatar tròn đè mép có nút máy ảnh + Tên/Bio + 2 nút ngang (`Đổi Danh hiệu` | `Chỉnh sửa hồ sơ`) + tab con (`Tất cả | Huy hiệu | Bạn bè`) + mục `Xem nhanh` thân thiện cho học sinh, không nhồi nhét thông số kỹ thuật.
     - `AppSettingsScreen` (`Menu & Cài đặt` riêng): Thẻ tài khoản trên đầu + `Lối tắt của bạn` + các mục gập/mở (`Cài đặt và quyền riêng tư ⌄`, `Game Quán Cafe`, `Trợ giúp và hỗ trợ ⌄`).
- **Nguồn yêu cầu:** User (`2026-12-04`) kèm ảnh chụp thực tế trên điện thoại và mẫu Facebook Profile / Menu.
- **Chủ sở hữu/reviewer:** AI + QuangDev.
- **Source refs đã đọc:** `services/api/app/routes/auth.py`, `services/api/app/web/portal.js`, `app/android/app/src/main/kotlin/com/mindclock/app/{MainActivity.kt,AlarmRingService.kt,AlarmRingActivity.kt}`, `app/lib/ui/features/cafe/views/{cafe_hub_screen.dart,cafe_playable_canvas.dart}`, `app/lib/ui/features/arena/views/arena_screen.dart`, `app/lib/ui/features/guest_shell/views/me_guest_screen.dart`, `.agents/skills/{mindclock-android-native,game-design,vietnamese-dev}/SKILL.md`, `ponytail/SKILL.md`.

## Cổng trước coding

- [x] Đã đọc `.agents/skills/mindclock-android-native/SKILL.md`, `game-design`, `ponytail`, `vietnamese-dev` và kiểm tra contract `AGENTS.md §3` (Dừng khẩn cấp 1 chạm giữ nguyên, giữ nguyên toàn bộ asset).
- [x] Đã tìm đúng nguyên nhân gốc: `MainActivity.kt` thiếu `com.mindclock.app/google_auth` + `google-services.json` có `oauth_client: []`; `MaterialApp` thiếu `ThemeMode.light`; `ArenaScreen` thiếu `Scaffold` và trỏ nhầm `assets/game/...`.
- [x] `spec.md`, `plan.md`, `tests.md` có đủ AC ↔ TC mapping.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đủ trên code & test tự động.
- [x] `plan.md` đánh dấu thật.
- [x] `tests.md` ghi kết quả thật (`pytest`, `gradlew testDebugUnitTest`, `flutter test`, `flutter build apk --release`).
- [x] Docs chuẩn & `handoff.md` cập nhật kèm SHA push `origin/main`.
