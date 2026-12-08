# Worklog T152

## 2026-12-08
- Đọc toàn bộ `AGENTS.md` mới và rà soát toàn diện các màn hình Flutter + Godot.
- Xuất `[Phân tích & Mở rộng]` (luồng dữ liệu thật, 4 trạng thái UI, 3 điểm mù/rủi ro) trước khi sửa mã.
- **Godot 4.3 (`cafe_state.gd`, `cafe_main_controller.gd`) & Host (`godot_cafe_fullscreen_host.dart`):**
  - Đồng bộ hai chiều `todayFocusMinutes`, `audioMuted`, `bgmVolume`, `sfxVolume`, `voiceVolume`, `reduceMotion` giữa Flutter `CafeGraphicsSettings` và Godot `CafeState` (`cafeAudioToggled`).
  - Khởi tạo `ChillBgmPlayer` phát nhạc lặp thật (`bgm/lofi_cafe_loop.wav` ở phòng học solo & sảnh quán, `pvp_duel_loop.wav` ở phòng nhóm, `boss_focus_loop.wav` ở đấu trường), tự hạ `-10 dB` khi phát giọng đọc bài và có nút `Nhạc` / `Im` 1 chạm trên thanh góc kèm số phút học thật trong ngày (`%dp học`).
  - Vẽ lớp không gian chill (`_draw_chill_study_ambiance`): tia nắng chiều ấm, quầng đèn bàn dịu quanh ghế học, khói trà/cà phê bay nhẹ trên ly nước và vòng tập trung êm khi đang bấm giờ — tự đứng yên tĩnh ấm khi `reduce_motion = true`.
  - Đổi lời mở đầu bạn cùng bàn sang giọng nhẹ nhàng khích lệ, rút gọn toàn bộ nút bấm về 2–4 từ hành động, bỏ chữ `Cache`, khóa chống bấm liên tục `_npc_ask_in_flight` và báo toast khi mạng yếu rơi về câu trên máy.
- **Flutter (`diagnostic_question_bank.dart`, `diagnostic_practice_sheet.dart`, `commitment_group_screen.dart`, `cafe_hub_screen.dart`, `cafe_game_settings_panel.dart`, `today_screen.dart`, `me_guest_screen.dart`, `question_diagram_card.dart`):**
  - Tăng cường `DiagnosticQuestion.cleanStudentUiText` quét lặp 4 vòng gỡ sạch cả ngoặc lồng `((7,0 – 8,5 điểm · Bám sát...))` cùng mọi nhãn `Gemini`, `VNHSGE`, `MULTIPLE_CHOICE`, `Nguồn:`, `Khuôn mẫu`.
  - Xóa hoàn toàn 4 đối thủ giả trong `DiagnosticPracticeSheet` và điểm/giây giả trong `CommitmentGroupScreen`; chỉ hiển thị số liệu thật từ `learningLedger`, `weeklyLeaderboard.entries` (khi có) và `CommitmentGroupDetail`.
  - Xóa sạch nhãn kỹ thuật (`FPS`, `BGM`, `SFX`, `3 bus`, `Reduce Motion`, `16:9 Ngang`), bỏ các dòng subtitle giải thích thừa dưới tiêu đề, rút gọn nút bấm về 2–4 từ.
  - Bổ sung đủ 4 trạng thái UI: thẻ đang tải, thẻ rỗng (`Tải lại đề`), thẻ/banner lỗi mạng tách biệt (`group-screen-error-card` không còn rơi nhầm sang empty hero; `diagnostic-offline-fallback-banner` có nút `Thử lại`), cắt tràn `ellipsis` cho tên dài và khóa chống bấm đúp (`_submittingAnswer`, `_schedulingAlarm`).
- **Kiểm thử & Đóng gói:**
  - `flutter analyze --no-pub`: `No issues found!`.
  - `flutter test --no-pub` (`t099`, `t102`, `t128`, `t151`, `t152`): `22/22 passed`.
  - `python -u scripts/build_godot_cafe.py`: `GODOT_HEADLESS_TEST_PASS` + WebGL2 bundle `43.38 MB`.
  - `gradlew :app:testDebugUnitTest --no-daemon`: `BUILD SUCCESSFUL`.
