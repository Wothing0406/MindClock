# Worklog — T224

- `2027-01-02 23:00`: Khởi tạo T224 từ 10 ảnh lỗi thực tế người dùng gửi; chẩn đoán đủ 7 nhóm lỗi P0/P1 tại `.team/qa_critic_report_t224.md`.
- `2027-01-02 23:12`: Hoàn tất sửa P0-1 (`sw.js`), P0-2 (`/ws/realtime` `4401` + backoff), P0-6 (anti-bypass), P0-3/P0-4 (Godot hitboxes, bubble clamp, contrast, TF4 inline, 0 `Elo`, `1x²` → `x²`), P0-5/P0-7 (tách Game/App Web & Android, TF4 inline Flutter).
- `2027-01-02 23:17`: Thêm giải thích TF4 inline trong `AiPracticeAndTutorScreen.tsx`; chuẩn hóa nhãn Godot `Bàn Tự Học` / `Đấu 1v1 · Nhóm`, test headless PASS, export WebGL2 + `.gz` + đồng bộ Android; `services/api` SQLite pytest `7 passed`.
- `2027-01-02 23:24`: Build Android Release APK `0.5.1+8` (`95894314` bytes, 445.1s).
- `2027-01-02 23:26`: CDP phát hiện thêm lỗi thật `window.MindClockHost.emitToNative is not a function` do `CafeGameScreen.tsx` ghi đè `win.MindClockHost`; đã sửa gọi `receiveFromNative()`, rebuild & re-test `TSC=0 VITEST=0 BUILD=0`, re-run CDP xác nhận **`consoleErrors: []`** trên cả desktop & mobile.
- `2027-01-02 23:29`: Commit & push `d573e04` lên `origin/main`.
- `2027-01-02 23:32`: Deploy live lên VPS `dell` (`selfhost-api-1`, `selfhost-ios-web-api-1`, `selfhost-ios-pwa-1` healthy), upload `game_godot/build/web/` (kèm `.gz`) và `mindclock-android.apk` (`95894314` B). Xác minh external & origin pass toàn bộ (ghi nhận Cloudflare managed challenge chặn bare CLI trên HTML/JS/WS).
