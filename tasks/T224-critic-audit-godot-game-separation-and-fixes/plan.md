# Plan — T224

- [x] Bước 1: Lập báo cáo phản biện `.team/qa_critic_report_t224.md` và hồ sơ task T224.
- [ ] Bước 2: Sửa `sw.js`, `/ws/realtime` 403 + backoff client, AI anti-bypass + unit tests.
- [ ] Bước 3: Sửa toàn bộ `game_godot/` (hitboxes, Y-sort, bóng thoại, contrast, TF4 inline, 0 Elo, `1x²`→`x²`, chat ẩn mặc định, modal cố vấn, `Đấu Solo` combat thật), chạy headless test & export WebGL.
- [ ] Bước 4: Tách Game/App trên Web PWA + Android Flutter, inline TF4, bump `2027.01.03-t224` & `0.5.1+8`, build APK.
- [ ] Bước 5: Chạy Chrome CDP desktop/mobile + mở kiểm tra ảnh bằng mắt.
- [ ] Bước 6: Commit, push `origin/main`, deploy live VPS `dell` (API + BFF + PWA + Godot WebGL + APK `0.5.1+8`), xác minh live & đóng task.
