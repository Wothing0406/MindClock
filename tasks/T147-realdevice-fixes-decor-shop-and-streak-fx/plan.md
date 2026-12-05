# Kế hoạch thực hiện T147

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Backend: `STREAK_SHIELD_COST_COINS = 45` + daily `05:00` VN curriculum warmup helper (`wallet_service.py`, `question_generator.py`, `main.py`, `pytest`) | `pytest` pass `6/6` | [x] |
| 2 | Flutter Persistence & Streak UI: `ownedDecorIds`, `equippedDecorIds`, `buyStreakShieldWithCoins`, `MindClockStreakFlameBanner`, `TodayScreen`, `godot_cafe_fullscreen_host.dart` | `flutter analyze` `0 issues` + `flutter test` t147 xanh | [x] |
| 3 | Godot Real-Device Fixes & Meta-Game: `wall-clock` timer, auto `00:00` checkup, khóa lách `Đóng` break check, Shop Decor + Khiên Chuỗi, Streak Flame & Burst FX, lưu local/host | `build_godot_cafe.py` PASS + WebGL2 `43.35 MB` | [x] |
| 4 | Cập nhật `content-matrix-2026-12-05.md`, `01-hien-trang.md`, `tests.md`, `handoff.md`, rebuild Docker + APK release, push GitHub | `check_docs_links.py`, `check_task_records.py`, Docker, APK `85.7 MB` & push thành công | [x] |
