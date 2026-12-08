# Tests T152

Ngày chạy: `2026-12-08` · Môi trường: `Windows 11 + Flutter 3.x + Godot 4.3.stable + Android Gradle JBR 21`

| TC | AC | Mô tả | Lệnh / Cách chạy | Kết quả |
| --- | --- | --- | --- | --- |
| TC-T152-01 | AC-T152-01, AC-T152-03 | Godot headless kiểm chứng `bgm_player` nạp `lofi_cafe_loop.wav`, nút `Nhạc` / `Im` bật/tắt thật, hiển thị `135p học` thật từ host, vệt nắng & khói ly nước đóng băng khi `reduce_motion = true`, sạch chữ `Cache` | `python -u scripts/build_godot_cafe.py` | **PASS** (`GODOT_HEADLESS_TEST_PASS`, WebGL2 `43.38 MB`) |
| TC-T152-02 | AC-T152-02, AC-T152-03, AC-T152-04 | `DiagnosticPracticeSheet` lọc sạch cả ngoặc lồng tiêu đề chuyên đề, không còn 4 tên đối thủ giả, chỉ hiện kết quả thật từ `learningLedger`, xử lý đủ trạng thái rỗng (`Tải lại đề`) / lỗi mạng (`Thử lại`) / chống bấm đúp | `flutter test --no-pub test/t152_chill_study_room_and_clean_ui_audit_test.dart test/t151_clean_ui_diagram_race_and_group_alarm_test.dart` | **PASS** (`7/7` trong `t151` + `t152`) |
| TC-T152-03 | AC-T152-02, AC-T152-04 | `CommitmentGroupScreen` không còn điểm/giây giả, hiển thị riêng trạng thái lỗi mạng (`group-screen-error-card` + `Thử lại`) tách khỏi trạng thái chưa có nhóm, ẩn nút đề nhóm khi chưa gắn callback thật, khóa chống bấm đúp đặt chuông | `flutter test --no-pub test/t152_chill_study_room_and_clean_ui_audit_test.dart` | **PASS** |
| TC-T152-04 | AC-T152-03 | `CafeHubScreen` & `CafeGameSettingsPanel` sạch từ kỹ thuật (`FPS`, `BGM`, `SFX`, `3 bus`, `Reduce Motion`, `16:9`, `Cache`), hoạt động mượt ở `320dp` | `flutter test --no-pub test/t099_cafe_audio_settings_test.dart test/t102_separate_app_and_game_settings_test.dart test/t128_burn_clock_cafe_game_loop_test.dart` | **PASS** (`22/22` tổng cộng) |
| TC-T152-05 | AC-T152-01..04 | `flutter analyze --no-pub`, Kotlin `:app:testDebugUnitTest --no-daemon`, `check_task_records.py`, xuất `dist/apk/mindclock-release.apk` | `flutter analyze --no-pub` + `gradlew :app:testDebugUnitTest` + `flutter build apk --release` | **PASS** (`No issues found!`, `BUILD SUCCESSFUL`) |
