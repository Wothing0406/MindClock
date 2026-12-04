# Spec T125 — PvP 1v1 Balance, Group Room Mini-Event, Clean Legacy Clutter & Product Release

## Tiêu chí nghiệm thu (AC)
- **AC1 — Sạch 100% Rác Dev/Demo & Cheat:**
  - Web `portal.js` bỏ hoàn toàn listener auto-win `btn-skill-1`/`btn-skill-2`/`Digit1`/`Digit2` gọi `resolveBossAttempt(true)` khi chưa giải đề, xóa dead listeners `btn-hitbox-toggle`/`btn-clean-cache`/`web-cache-status`, khóa `[B]` hitbox debug sau cờ `?debug=1`.
  - Flutter không có nút/status debug trong build release (`if (kDebugMode)`), 14 NPC & hero chạy nhịp `idle-0..3` mượt mà khi `!reduceMotion`.
- **AC2 — Cân bằng Chiêu & Độ khó PvP 1v1:**
  - Flutter `BotDifficulty` có thêm **`caoThu` (`92%`)** tự động xuất hiện ở `ArenaScreen`, cộng quy tắc **`enableBalancedCounter`** trong `settleSoloRound` (+1 Qi phản công khi giữ `Ward >= 12` hứng đòn `>= 35`) mà vẫn giữ nguyên `solo-three-v0.1` baseline mặc định.
  - Web Sân Đấu Boss & 1v1 (`?v=t125`) có **Độ khó `#boss-difficulty-select` (0.8x / 1.0x / 1.3x / 1.55x)** + **Qi (`0..3`) & Giáp (`50/50`)** + 3 nút chọn thế chiêu (`Đánh thường 0 Qi`, `Chiêu 1 -1 Qi +12 Giáp`, `Tuyệt Kỹ -2 Qi 52 ST`) chỉ kích hoạt khi trả lời đúng câu hỏi.
- **AC3 — Mini-Event Trong Phòng Nhóm (`group-study-room`):**
  - Web (`#btn-group-event` + `#group-event-dialog`) và Flutter (`cafe-group-mini-event-btn` + `_showGroupMiniEventSheet`) cung cấp Mini-Event **"Sóng Đồng Đội Trà Sữa"** đúng môn học + nút **Cổ vũ nhóm (`Cheer`)**, hoàn thành cộng `+12 Xu` & `+1 Ấm Trà Sữa Nhóm`, không phạt khi bỏ qua hoặc rời phòng.
- **AC4 — Kiểm chứng & Xuất Product:**
  - Pass `node --check`, `pytest` (`test_t109` & combat/auth suites), `flutter analyze --no-pub`, `flutter test --no-pub` (`solo_arena_engine_test.dart`, `t105`, toàn bộ Cafe/Arena suites), `check_docs_links.py`, `check_task_records.py`.
  - Chạy `flutter build apk --release --dart-define=MINDCLOCK_API_BASE_URL=https://api.ieltsoasis.site` xuất ra `app/build/app/outputs/flutter-apk/app-release.apk` thật (ghi nhận kích thước + SHA256 + trạng thái signing/Docker thật).
