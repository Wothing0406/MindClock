# Plan T148

- [x] Bước 1: Cập nhật `AlarmRingService.kt` thêm `MAX_CONTINUOUS_RING_MS = 900_000L` (15 phút), tăng dần âm lượng (`CRESCENDO_DURATION_MS = 60_000L`), `ACTION_AUTO_TIMEOUT`, handler tự tắt sau 15 phút reo liên tục và hủy timer đúng vòng đời.
- [x] Bước 2: Cập nhật `AlarmRingActivity.kt` dọn toàn bộ hint `Dừng khẩn cấp` sang hướng dẫn `Mở câu hỏi` + tự tắt sau 15 phút.
- [x] Bước 3: Cập nhật `app_strings.dart`, `alarm_ring_screen.dart`, `practice_session_screen.dart`, `guest_workspace_view_model.dart` cho sạch copy `Dừng khẩn cấp`.
- [x] Bước 4: Bổ sung test Kotlin (`AlarmRingPrivacyAndStateTest.kt`) và Flutter (`t148_alarm_autostop_and_clean_ring_test.dart`).
- [x] Bước 5: Cập nhật `AGENTS.md`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/02-bao-thuc-android.md`, `docs/00-start/01-hien-trang.md`.
- [x] Bước 6: Chạy `:app:testDebugUnitTest`, `flutter analyze`, `flutter test`, `check_docs_links.py`, `check_task_records.py`, build release APK (`dist/apk/mindclock-release.apk`).
