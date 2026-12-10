# Handoff — T175

- **Trạng thái:** `verifying`
- **Thay đổi đã kiểm thử local (2026-12-10):**
  1. Backend (`services/api`, `services/ios_web_api`): nâng cấp CoVe prompt + pacing clamp + sửa fallback Lớp 10/11 + sửa `shortAnswer` dict + thêm `/v1/app-version` & `/api/v1/app-version`.
  2. Web PWA (`apps/ios-pwa`): SW `v15` tự purge cache + `updateChecker.ts` + banner cập nhật + Nginx `no-cache` trên `index.html`, lịch học 1–2 chạm, `AlarmEditorModal`/`OnboardingPlanModal` gọn, `CafeGameScreen` `postMessage` + `Né đòn`, `tfDraft` null, `FocusShiftScreen` tự chốt ca khi hết giờ.
  3. Android (`app`): `0.2.0+2`, `AppUpdateService` + `MainActivity.kt` `openExternalUrl` + gỡ host cũ `ieltsoasis.site`, cập nhật `auth_screen.dart` & `app_settings_screen.dart`, lịch học 1–2 chạm & sửa `day_schedule_timeline_card.dart`/`timetable_profile_screen.dart`/`today_screen.dart`/`alarm_config_screen.dart`.
  4. Godot (`game_godot`): tách layer va chạm, collider prop thật, ellipse AoE isometric, Dodge cooldown, chặn thưởng sai khi `DEFEAT`, fix Part III `canonical_answer`, load `idle-0.png`, scale bạn học `1.05`, Việt hóa HUD, export `build/web` & copy sang `app/android/app/src/main/assets/godot_cafe`.
- **Rủi ro / Việc còn lại trước khi gắn `done`:**
  - `deploy_to_vps.py` chưa SSH được vào `100.127.204.9:22` do `Tailscale` đang ở trạng thái dừng (`Tailscale is stopped.`).
- **Điểm tiếp tục chính xác:** Bật lại Tailscale trên Windows rồi chạy `.\services\api\.venv\Scripts\python.exe "C:\Users\QuangDev\.gemini\antigravity\brain\cdbf2504-88e3-4ece-8fb8-362b8f02d781\scratch\deploy_to_vps.py"` để đẩy gói `138.29 MB` (đã có `app-release.apk` mới `91,140,974` bytes) lên VPS và kiểm tra `/v1/app-version`, `/api/v1/app-version`, `Cache-Control` trên `https://mindclock.online`.
