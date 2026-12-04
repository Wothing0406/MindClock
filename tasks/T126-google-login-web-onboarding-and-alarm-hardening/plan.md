# Plan T126

1. [x] Backend (`services/api/app/routes/auth.py`): bổ sung `isNewUser` cho `/v1/auth/register`, `/v1/auth/login` và `/v1/auth/google`.
2. [x] Web (`services/api/app/web/{index.html,portal.css,portal.js}`, `?v=t126`):
   - Preload `/v1/auth/providers`, cải thiện `#google-gsi-btn` / `#btn-google-signin` khi One-Tap bị chặn.
   - Xây Wizard 3 bước `#onboarding-dialog` (Biệt danh + Khối lớp + Hero -> Chọn nhiều môn + Mục tiêu + Giờ dậy -> Xác nhận `PATCH /v1/me`) mở tự động cho user mới và qua `#btn-open-onboarding`.
3. [x] Flutter + Android Google Login & Vào nhanh (`app/android/app/build.gradle.kts`, `GoogleAuthBridgeHandler.kt`, `MainActivity.kt`, `firebase_auth_gateway.dart`, `personal_flow_view_model.dart`, `account_auth_card.dart`, `welcome_screen.dart`, `auth_screen.dart`, `mindclock_shell_screen.dart`).
4. [x] Android Alarm Hardening (`AlarmRingService.kt`, `AlarmRingActivity.kt`, `AlarmVolumeAndKeyGuardTest.kt`): nâng sàn âm lượng `>= 70%` `STREAM_ALARM` + `AudioFocusRequest` + chặn phím cứng `VOLUME_*` / `BACK` khi đang reo, giữ nguyên `Dừng khẩn cấp` 1 chạm.
5. [x] Giao diện Sáng ấm, sửa `ArenaScreen` + `CombatCatalog`, dựng Mobile 2D Landscape RPG Game Engine (`cafe_hub_screen.dart`, `cafe_landscape_game_screen.dart`, `cafe_playable_canvas.dart`, `cafe_in_game_overlays.dart`) và tách `MeGuestScreen` (Facebook Profile) + `AppSettingsScreen` (Facebook Menu Accordion).
6. [x] Hoàn tất `:app:testDebugUnitTest`, rebuild `app-release.apk`, chạy `check_docs_links.py` & `check_task_records.py`, cập nhật `01-hien-trang.md` & `handoff.md`, commit & push `origin/main`.
