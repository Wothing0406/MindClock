# Worklog T148

## 2026-12-05
- Bổ sung `MAX_CONTINUOUS_RING_MS = 300_000L` (5 phút), `ACTION_AUTO_TIMEOUT`, `scheduleAutoTimeout`, `cancelAutoTimeout`, `handleAutoTimeout` trong `AlarmRingService.kt` để tự tắt chuông/rung/notification và ghi nhận `auto_timeout_5m` (`0 Chuỗi · 0 EXP`) nếu người học không mở hoặc không hoàn thành câu hỏi sau 5 phút reo liên tục.
- Dọn toàn bộ thông báo/hint `Dừng khẩn cấp` ở `AlarmRingActivity.kt`, `app_strings.dart`, `alarm_ring_screen.dart`, `practice_session_screen.dart`, `guest_workspace_view_model.dart`.
- Cập nhật `AGENTS.md`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/02-bao-thuc-android.md`, `docs/00-start/01-hien-trang.md`.
- Bổ sung test `AlarmRingPrivacyAndStateTest.kt` và `t148_alarm_autostop_and_clean_ring_test.dart`.
