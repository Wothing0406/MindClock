# T152 — Phòng Học Chill Tạo Động Lực & Rà Soát Làm Sạch Toàn Bộ UI Theo Quy Tắc Mới AGENTS.md

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Phòng học Chill tạo động lực thật (`solo-study-room`, `group-study-room`, `cafe-main` & nối `GodotCafeFullscreenHost`):**
     - Kết nối vòng lặp nhạc nền thật có sẵn (`bgm/lofi_cafe_loop.wav`, `pvp_duel_loop.wav`, `boss_focus_loop.wav`) với 3 thanh âm lượng thật từ Flutter sang Godot (`audioMuted`, `bgmVolume`, `sfxVolume`, `voiceVolume`, `reduceMotion`), tự hạ âm nền khi phát thoại và có nút bật/tắt `Nhạc Chill` 1 chạm ngay trên thẻ góc phòng.
     - Bổ sung không gian học ấm áp có động lực: vệt nắng ấm nhẹ, quầng đèn bàn dịu, làn khói trà/cà phê bay chậm trên ly nước (tự đứng yên khi bật `Giảm chuyển động`), lời chào bạn học nhẹ nhàng không hối thúc và dòng ghi nhận phút tập trung thật trong ngày.
  2. **Xóa 100% UI giả / số liệu bịa (`AGENTS.md ## 2`):**
     - Xóa 4 dòng học sinh giả (`Minh Khoa`, `Bảo Ngọc`, `Gia Huy`, `Thảo Vy`) trong `DiagnosticPracticeSheet`, thay bằng thẻ đối chiếu tốc độ & điểm thật của chính người học (`learningLedger`) và chỉ hiện BXH cộng đồng khi có dữ liệu máy chủ thật.
     - Xóa điểm số/giây giả (`8.8 - i*0.4`, `39s`) và nút điểm danh giả không lưu server trong `CommitmentGroupScreen`; nối lưu chuông nhóm thật vào `GuestWorkspaceViewModel` + `AlarmSchedulerService`.
  3. **Làm sạch copywriting & Microcopy 2–4 từ (`AGENTS.md ## 1`):**
     - Đổi toàn bộ nhãn kỹ thuật còn sót (`FPS`, `BGM`, `SFX`, `3 bus`, `Reduce Motion`, `Cache`, `NPC`, `THPT 3 Phần`) sang từ tự nhiên đời thường; rút gọn nút bấm về 2–4 từ hành động trực tiếp và bỏ các dòng subtitle giải thích dài dòng dưới tiêu đề.
  4. **Đảm bảo đủ 4 trạng thái UI (`Đang tải`, `Rỗng`, `Lỗi/mất mạng`, `Dài/bấm liên tục`):**
     - Bổ sung thẻ rỗng, banner lỗi mạng/offline có nút `Thử lại` riêng biệt trên `DiagnosticPracticeSheet`, `CommitmentGroupScreen` (sửa lỗi rơi nhầm sang empty state khi API lỗi) và Godot HTTP fallback, kèm khóa chống bấm đúp.
- **Nguồn yêu cầu:** Yêu cầu người dùng + quy tắc mới tại `AGENTS.md` (`2026-12-08 17:52`).
- **Phạm vi file:**
  - `app/lib/ui/features/cafe/views/godot_cafe_fullscreen_host.dart`
  - `app/lib/ui/features/cafe/views/cafe_hub_screen.dart`
  - `app/lib/ui/features/cafe/views/cafe_game_settings_panel.dart`
  - `app/lib/ui/features/guest_shell/views/diagnostic_practice_sheet.dart`
  - `app/lib/ui/features/community/views/commitment_group_screen.dart`
  - `app/lib/ui/features/guest_shell/views/today_screen.dart`
  - `app/lib/ui/features/guest_shell/views/me_guest_screen.dart`
  - `game_godot/scripts/cafe_state.gd`, `game_godot/scripts/cafe_main_controller.gd`, `game_godot/tests/test_cafe_headless.gd`
  - `app/test/t099_cafe_audio_settings_test.dart`, `app/test/t102_separate_app_and_game_settings_test.dart`, `app/test/t151_clean_ui_diagram_race_and_group_alarm_test.dart`, `app/test/t152_chill_study_room_and_clean_ui_audit_test.dart`
  - `docs/00-start/01-hien-trang.md`

## Cổng trước coding

- [x] Đã đọc `AGENTS.md` mới và rà soát toàn bộ màn hình chính.
- [x] Đã xuất mục `[Phân tích & Mở rộng]` (luồng dữ liệu thật, 4 trạng thái UI, điểm mù/rủi ro).
- [x] `spec.md`, `plan.md`, `tests.md` có AC ↔ TC rõ ràng.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường.
- [x] Docs chuẩn được cập nhật.
- [x] `handoff.md` nêu cách kiểm tra, SHA commit trên `origin/main` và điểm tiếp tục.
