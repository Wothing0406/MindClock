# Bàn giao nhiệm vụ T152

- **Trạng thái cuối:** `done`
- **Tóm tắt thay đổi:**
  1. **Phòng học Chill tạo động lực thật (`game_godot/scripts/cafe_state.gd`, `game_godot/scripts/cafe_main_controller.gd`, `app/lib/ui/features/cafe/views/godot_cafe_fullscreen_host.dart`):**
     - Nối đồng bộ hai chiều `todayFocusMinutes`, `audioMuted`, `bgmVolume`, `sfxVolume`, `voiceVolume`, `reduceMotion` giữa Flutter và Godot (`cafeAudioToggled`).
     - Bổ sung `ChillBgmPlayer` phát nhạc lặp Lo-Fi thật (`bgm/lofi_cafe_loop.wav` ở phòng học cá nhân & sảnh quán, `pvp_duel_loop.wav` ở phòng nhóm, `boss_focus_loop.wav` ở đấu trường), tự hạ `-10 dB` khi phát giọng đọc bài, nút `Nhạc` / `Im` 1 chạm và huy hiệu phút học thật trong ngày (`%dp học`).
     - Bổ sung `_draw_chill_study_ambiance` vẽ tia nắng chiều ấm, quầng đèn bàn dịu quanh ghế ngồi, làn khói trà/cà phê bay chậm trên ly nước và vòng tập trung êm khi bấm giờ — tự đứng yên khi `reduce_motion = true`.
  2. **Rà soát & làm sạch toàn bộ UI theo quy tắc `AGENTS.md` mới (`diagnostic_question_bank.dart`, `diagnostic_practice_sheet.dart`, `commitment_group_screen.dart`, `cafe_hub_screen.dart`, `cafe_game_settings_panel.dart`, `today_screen.dart`, `me_guest_screen.dart`, `question_diagram_card.dart`):**
     - Lọc sạch cả ngoặc lồng trên tiêu đề chuyên đề, xóa 4 dòng đối thủ giả trong `DiagnosticPracticeSheet` và điểm/giây giả trong `CommitmentGroupScreen`, ẩn nút `Làm đề nhóm` khi chưa nối callback/workspace thật.
     - Đổi toàn bộ nhãn kỹ thuật (`FPS`, `BGM`, `SFX`, `3 bus`, `Reduce Motion`, `16:9 Ngang`, `Cache`) sang tiếng Việt tự nhiên, bỏ subtitle giải thích thừa và rút gọn nút bấm về 2–4 từ hành động.
     - Đảm bảo đủ 4 trạng thái UI (`Đang tải`, `Rỗng` có nút `Tải lại đề`, `Lỗi mạng` có thẻ/banner `Thử lại` tách riêng khỏi trạng thái chưa có nhóm, cắt tràn tên dài + khóa chống bấm đúp).
- **Kiểm thử đã chạy (`2026-12-08`, Windows 11 + Flutter 3.x + Godot 4.3 + JBR 21):**
  - `flutter analyze --no-pub`: `No issues found!`
  - `flutter test --no-pub` (`t099`, `t102`, `t128`, `t151`, `t152`): `22/22 passed`
  - `python -u scripts/build_godot_cafe.py`: `GODOT_HEADLESS_TEST_PASS` + WebGL2 export `43.38 MB`
  - `gradlew.bat :app:testDebugUnitTest --no-daemon`: `BUILD SUCCESSFUL`
  - `dist/apk/mindclock-release.apk`: `90,422,827` bytes (`86.2 MB`), SHA256 `64569C57B2CD8E11B0C6DDE042BF92ED73F87DE35C19DAE8B4E5C9A86ACBCCF8`
- **Rủi ro / lưu ý còn lại:** Kiểm thử thực tế âm lượng Lo-Fi chill và chuyển cảnh trên thiết bị Android vật lý khi cài `dist/apk/mindclock-release.apk`.
- **Điểm tiếp tục chính xác:** Cài đặt `dist/apk/mindclock-release.apk` lên máy Android thật để trải nghiệm thực tế Phòng Học Chill, Luyện đề sạch nhãn kỹ thuật và Chuông hẹn giờ nhóm.
- **Git:** Đã commit & push `86e45b2` lên nhánh `main` (`origin/main`).
