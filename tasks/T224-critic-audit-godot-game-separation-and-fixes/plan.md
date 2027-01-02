# Plan — T224

- [x] Bước 1: Lập báo cáo phản biện `.team/qa_critic_report_t224.md` và hồ sơ task T224.
- [x] Bước 2: Sửa `sw.js`, `/ws/realtime` 403 + backoff client, AI anti-bypass + unit tests.
- [x] Bước 3: Sửa toàn bộ `game_godot/` (hitboxes, Y-sort, bóng thoại, contrast, TF4 inline, 0 Elo, `1x²`→`x²`, chat ẩn mặc định, modal cố vấn, nhãn `Bàn Tự Học` / `Đấu 1v1 · Nhóm`), chạy headless test & export WebGL2 + `.gz` + đồng bộ Android assets.
- [x] Bước 4: Tách Game/App trên Web PWA + Android Flutter, sửa `window.MindClockHost` overwrite, thêm TF4 inline (`AiPracticeAndTutorScreen.tsx` & `diagnostic_practice_sheet.dart`), bump `2027.01.03-t224` & `0.5.1+8`, build APK `95894314` B.
- [x] Bước 5: Chạy Chrome CDP desktop/mobile (`consoleErrors: []`, `swErrors: []`, `ws403: []`, `http405: []`, `overflowX: false`, `bannedHit: null`) + mở kiểm tra đủ 5 ảnh bằng mắt.
- [x] Bước 6: Commit (`d573e04`), push `origin/main`, deploy live VPS `dell` (API + BFF + PWA + Godot WebGL2 + APK `0.5.1+8`), xác minh live/origin & đóng task.
