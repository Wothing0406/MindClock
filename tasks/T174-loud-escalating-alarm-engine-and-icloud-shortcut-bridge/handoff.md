# Handoff — T174

- **Trạng thái:** `done`
- **Thay đổi chính:**
  - `apps/ios-pwa/src/lib/soundEngine.ts`, `WebAlarmRingerModal.tsx`, `AlarmEditorModal.tsx`, `App.tsx`, `TodayDashboardScreen.tsx`: bộ chuông PCM WAV 16-bit kết hợp WebAudio đa hài nén âm lượng tăng dần `22% → 100%` (tự mở khóa từ thao tác chạm đầu tiên + `WakeLock`), có nút `Kêu thử chuông` và `firedKey` gắn `revision`.
  - `services/ios_web_api/app/services/shortcut_bundle_service.py`, `alarm_group_service.py`, `routers.py`, `schemas.py` & `apps/ios-pwa/src/lib/shortcutCatalog.ts`, `SettingsModal.tsx`, `IosOnboardingGuide.tsx`, `ShortcutHubCard.tsx`, `CommitmentGroupsModal.tsx`, `sw.js` (`v14`): bỏ hoàn toàn link `.shortcut` chưa ký, thêm `GET/POST /api/v1/shortcuts/icloud-link` (mở 1 chạm kiểu `phimtat.vn`), `GET /api/v1/shortcuts/mindclock.mobileconfig` (hồ sơ WebClip cài biểu tượng PNG 180x180), và fallback rõ ràng.
  - `app/lib/data/services/firebase_auth_gateway.dart` & `dist/apk/mindclock-android.apk`: nhận diện header `cf-mitigated: challenge`, không gọi lặp `/v1/auth/login` 2 lần, đóng gói lại APK `86.9 MB`.
- **Kiểm thử & Triển khai (`2026-12-10`):**
  - `pytest services/ios_web_api/tests`: `7 passed`
  - `npm --prefix apps/ios-pwa test -- --run`: `22 passed`, `tsc -b && vite build` thành công.
  - `flutter analyze --no-pub lib/data/services/firebase_auth_gateway.dart` (0 issues), `flutter test --no-pub test/t170_android_auth_and_diagram_parity_test.dart` (`4 passed`), `flutter build apk --release --dart-define=MINDCLOCK_API_BASE_URL=https://mindclock.online` (`86.9 MB`).
  - Triển khai VPS `100.127.204.9`: 6/6 container `Up (healthy)`, loopback `MC=200`, `MANIFEST=200`, `APK=206`.
- **Rủi ro / Hành động phía Cloudflare Dashboard:** `curl.exe https://mindclock.online/v1/health` vẫn nhận `403 Cf-Mitigated: challenge` từ edge Cloudflare trước khi chạm VPS -> chủ tên miền cần tắt `Under Attack Mode` và thêm Custom Security Rule `Skip` cho URI Path `/v1/` và `/api/`.
- **Điểm tiếp tục chính xác:** Dán link `https://www.icloud.com/shortcuts/...` sau khi tạo/chia sẻ phím tắt `MindClock_Alarm` trên iPhone vào `Cài đặt -> Thiết bị -> Lưu liên kết` để mọi người dùng mở 1 chạm kiểu `phimtat.vn`.
