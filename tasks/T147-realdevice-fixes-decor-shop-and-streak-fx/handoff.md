# Bàn giao nhiệm vụ T147

- **Trạng thái cuối:** `done`
- **Đã làm:**
  - Vá 4 lỗ hổng vận hành thực (`wall-clock` timer theo `Time.get_unix_time_from_system()`, tự mở checkup khi về `00:00`, khóa lách nút `Đóng` khi `break_check`, đồng bộ `-5 Xu` / Khiên Chuỗi / Decor qua `godot_cafe_fullscreen_host.dart` + `user://mindclock_cafe_meta.cfg` + vòng lặp warmup AI `05:00` sáng).
  - Xây Meta-Game giữ chân: **Shop Decor Phòng Solo lưu bền** (5 món đặt quanh bàn học), **Thẻ Bảo Lưu Chuỗi (`45 Xu`)** đồng bộ `wallet_service.py` / `CafeEconomyState` / `CafeState`, và **Hiệu ứng Ngọn lửa Chuỗi động** (`MindClockStreakFlameBanner` + Godot `celebrate_streak_upgrade`).
  - Rà soát chính xác trạng thái Camera (chỉ phục vụ tùy chọn chụp bài viết tay/TKB) & Mic (`RecognizerIntent` TTS/STT hỏi Cố vấn chạy thật; Live Room Voice hiện mới bật/gửi trạng thái WebSocket `voice_signal`, chưa nối WebRTC peer audio track).
- **File/code/docs thay đổi:** `services/api/app/{main.py,services/wallet_service.py,services/question_generator.py}`, `services/api/tests/test_t147_warmup_and_wallet_shield.py`, `app/lib/domain/models/cafe_pact_quest_models.dart`, `app/lib/ui/core/widgets/mindclock_streak_badge.dart`, `app/lib/ui/features/guest_shell/{view_models/guest_workspace_view_model.dart,views/today_screen.dart}`, `app/lib/ui/features/personal_flow/view_models/personal_flow_view_model.dart`, `app/lib/ui/features/cafe/views/godot_cafe_fullscreen_host.dart`, `app/test/t147_decor_streak_shield_test.dart`, `game_godot/scripts/{cafe_state.gd,cafe_main_controller.gd}`, `game_godot/tests/test_cafe_headless.gd`, `content-matrix-2026-12-05.md`, `docs/00-start/01-hien-trang.md`, `tasks/T147-realdevice-fixes-decor-shop-and-streak-fx/*`.
- **Test đã chạy (`2026-12-05`):**
  - `pytest` (`test_t147`, `test_t146`, `test_t130`): **6 passed**.
  - `python -u scripts/build_godot_cafe.py`: **GODOT_HEADLESS_TEST_PASS coins=110 practiced=9** + WebGL2 `43.35 MB`.
  - `flutter analyze --no-pub`: **0 issues**; `flutter test --no-pub test/t147_decor_streak_shield_test.dart`: **All tests passed!** (và `+20 passed` trên `t100`, `t141..t144`, `study_focus_local_test`).
  - Live Docker `api-api-1`: rebuilt (`/v1/health` HTTP 200 OK).
  - Release APK: `dist/apk/mindclock-release.apk` (`89,822,935` bytes / `85.7 MB`, SHA256 `11423EF7C83A9C2BA7A89479A60CCF5A64988008236453C3F0AF6C6726E4B0A1`).
  - `check_docs_links.py` (`1134` md) & `check_task_records.py`: **PASS**.
- **Test chưa chạy/giới hạn:** Chưa test WebRTC voice stream trên 2 máy Android thật (vì tính năng live audio relay giữa peers chưa nối WebRTC SDP/ICE & sink).
- **Điểm tiếp tục chính xác:** Nếu muốn Live Room Mic truyền tiếng nói thật giữa bạn bè trong `Nhóm`, cần task riêng nối `RTCPeerConnection` SDP/ICE qua `cafe_world_hub.py` + `flutter_webrtc` hoặc LiveKit.
- **Git:** Nhánh `main` — commit chính `6843231f06348c7d5d2bf8a2087b86ce1ccc5439` đã push và xác minh trên `origin/main` (`77b6c25..6843231`).
