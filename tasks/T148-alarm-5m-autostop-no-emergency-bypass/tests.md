# Tests T148

| TC | AC | Mô tả | Lệnh / Cách chạy | Kết quả (`2026-12-05`, Windows 11) |
| --- | --- | --- | --- | --- |
| TC-T148-01 | AC-T148-01 | Kiểm tra `MAX_CONTINUOUS_RING_MS == 900_000L`, `CRESCENDO_DURATION_MS == 60_000L`, `ACTION_AUTO_TIMEOUT`, `shouldAutoStopAfter`, `computeCrescendoGain` | `.\gradlew :app:testDebugUnitTest --no-daemon` | **PASS** (`BUILD SUCCESSFUL in 36s`) |
| TC-T148-02 | AC-T148-02, AC-T148-03 | `AlarmRingScreen` challenge mode không có nút `Dừng khẩn cấp`, copy nhắc `15 phút`; `t147` không hồi quy | `flutter test test/t148_alarm_autostop_and_clean_ring_test.dart test/t147_decor_streak_shield_test.dart` | **PASS** (`+2: All tests passed!`) |
| TC-T148-03 | AC-T148-04 | Phân tích tĩnh Flutter & kiểm tra liên kết docs/tasks | `flutter analyze --no-pub`, `python scripts/check_docs_links.py`, `python scripts/check_task_records.py` | **PASS** (`No issues found!`, `PASS local links in 1140 Markdown files`, `Task records OK`) |
| TC-T148-04 | AC-T148-04 | Build Product Release APK | `flutter build apk --release --no-pub` | **PASS** (`89,822,935` bytes, SHA256 `DDDAAF60EB6EAC98B9FCFF31C97AFB9B866E8E2B3B7BE8D503C3D6B49278D2B8`) |
