# Handoff — T175

- **Trạng thái:** `done`
- **Commit & Nhánh:** `origin/main` (commit mã nguồn `f90ca3c` + cập nhật hồ sơ T175 `done`)
- **Thay đổi đã kiểm thử & triển khai thực tế (2026-12-10 → 2026-12-12):**
  1. Backend (`services/api`, `services/ios_web_api`): nâng cấp CoVe prompt + pacing clamp + sửa fallback Lớp 10/11 + sửa `shortAnswer` dict + thêm `/v1/app-version` & `/api/v1/app-version`.
  2. Web PWA (`apps/ios-pwa`): SW `v15` tự purge cache + `updateChecker.ts` + banner cập nhật + Nginx `no-cache` trên `index.html`, lịch học 1–2 chạm, `AlarmEditorModal`/`OnboardingPlanModal` gọn, `CafeGameScreen` `postMessage` + `Né đòn`, `tfDraft` null, `FocusShiftScreen` tự chốt ca khi hết giờ.
  3. Android (`app`): `0.2.0+2`, `AppUpdateService` + `MainActivity.kt` `openExternalUrl` + gỡ host cũ `ieltsoasis.site`, cập nhật `auth_screen.dart` & `app_settings_screen.dart`, lịch học 1–2 chạm & sửa `day_schedule_timeline_card.dart`/`timetable_profile_screen.dart`/`today_screen.dart`/`alarm_config_screen.dart`.
  4. Godot (`game_godot`): tách layer va chạm, collider prop thật, ellipse AoE isometric, Dodge cooldown, chặn thưởng sai khi `DEFEAT`, fix Part III `canonical_answer`, load `idle-0.png`, scale bạn học `1.05`, Việt hóa HUD, export `build/web` & copy sang `app/android/app/src/main/assets/godot_cafe`.
  5. VPS (`100.127.204.9` / `https://mindclock.online`): triển khai Docker Compose (`selfhost-api-1`, `selfhost-ios-web-api-1`, `selfhost-ios-pwa-1` healthy), xác minh live `/v1/app-version`, `/api/v1/app-version`, `Cache-Control: no-cache`, `/sw.js` `v15`, `/download/mindclock-android.apk` (`91,140,974` bytes), `/godot-cafe/`, và `POST /v1/exams/generate-practice` Toán 10 HK1.
- **Lưu ý vận hành:** Trên máy Android cũ (`0.1.0+1`) đang cài bản cũ, cần cài đè APK `0.2.0+2` từ `https://mindclock.online/download` (tắt Bot Fight Mode trên Cloudflare nếu chưa tắt để app Android kết nối thẳng API); từ bản `0.2.0+2` trở đi hệ thống sẽ tự kiểm tra bản cập nhật.
- **Điểm tiếp tục chính xác:** Task T175 đã hoàn tất toàn bộ vòng lặp (code, test, build APK, deploy VPS, xác minh thực tế). Nếu có nhu cầu mới, mở task kế tiếp `T176` theo roadmap.
