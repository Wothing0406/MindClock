# Spec T152

## Acceptance Criteria

- **AC-T152-01 (Phòng học Chill & Âm thanh thật):** `GodotCafeFullscreenHost` truyền đầy đủ `audioMuted`, `bgmVolume`, `sfxVolume`, `voiceVolume`, `reduceMotion`, `todayFocusMinutes` xuống Godot; `cafe_main_controller.gd` phát vòng lặp `lofi_cafe_loop.wav` / `pvp_duel_loop.wav` / `boss_focus_loop.wav` thật (tự hạ âm khi đọc thoại, tắt khi `audioMuted`), có nút `Nhạc Chill` 1 chạm, hiệu ứng ánh đèn bàn ấm + hơi khói ly nước tôn trọng `reduceMotion` và hiển thị phút tập trung thật.
- **AC-T152-02 (Không dữ liệu giả / Không nút chết):** Xóa toàn bộ danh sách đối thủ bịa trong `DiagnosticPracticeSheet` và điểm số/thời gian bịa trong `CommitmentGroupScreen`; mọi con số hiển thị đều lấy từ `LearningProgressLedger`, `WeeklySubjectLeaderboard` hoặc `CommitmentGroupHub` thật.
- **AC-T152-03 (Ngôn ngữ tự nhiên & Nút 2–4 từ):** Xóa các nhãn kỹ thuật (`FPS`, `BGM`, `SFX`, `3 bus`, `Reduce Motion`, `Cache`, `NPC`) trên các màn hình chính & cài đặt quán; rút gọn nhãn nút hành động về 2–4 từ tự nhiên, gọn chữ trên màn hẹp `320dp`.
- **AC-T152-04 (Đủ 4 trạng thái UI):** `DiagnosticPracticeSheet`, `CommitmentGroupScreen` và Godot Cafe xử lý rõ ràng trạng thái Đang tải, Rỗng (`_questions.isEmpty` / chưa có nhóm), Lỗi/mất mạng (có banner + nút `Thử lại`, không rơi nhầm sang màn rỗng) và khóa chống bấm đúp liên tục.
