# Tests — T174

| AC | Test Case | File kiểm thử | Kết quả |
| --- | --- | --- | --- |
| AC1 | Tổng hợp WAV chuông báo thức hợp lệ (`RIFF....WAVE`), tăng dần âm lượng `22% → 100%`, `WebAlarmRingerModal` hiển thị mức âm lượng & tự tắt sau 15 phút | `apps/ios-pwa/src/__tests__/t173ProductionReliability.test.tsx` | **PASSED** (`22/22` Vitest + `tsc -b && vite build`, `2026-12-10`) |
| AC2 | Không còn link `.shortcut` chưa ký; lưu & đọc link `icloud.com/shortcuts/...` + tải `.mobileconfig` WebClip hoạt động; nút bấm `<= 4` từ | `services/ios_web_api/tests/test_t168_auto_shortcuts_and_clean_ui.py` & Live VPS (`127.0.0.1:18088`) | **PASSED** (`7/7` pytest + Live `MC=200`, `MANIFEST=200`, `APK=206`) |
| AC3 | `FirebaseAuthGateway` không gọi lặp khi `CF_BROWSER_CHECK` + đóng gói APK phát hành mới (`86.9 MB`) | `app/lib/data/services/firebase_auth_gateway.dart` + `app/test/t170_android_auth_and_diagram_parity_test.dart` | **PASSED** (`flutter analyze` 0 issues + `4/4` test + `app-release.apk` `91123170` bytes) |
