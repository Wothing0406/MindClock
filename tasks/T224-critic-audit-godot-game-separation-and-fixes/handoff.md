# Bàn giao nhiệm vụ — T224

- **Trạng thái cuối:** `done`
- **Đã làm:** Khắc phục toàn bộ 7 nhóm lỗi P0/P1 từ 10 ảnh phản biện thực tế:
  - `sw.js` `mindclock-ios-shell-v24` có `safeCacheMatch` & `offlineResponse` (chặn `TypeError: Failed to convert value to 'Response'`).
  - `/ws/realtime` gọi `accept()` rồi `close(code=4401)` (chặn HTTP `403`); `apiClient.ts` dừng retry trên `4401`/`1008`/`4001` và backoff tối đa 3 lần.
  - AI anti-bypass trong `cafe_game_engine_service.py`: khóa nộp trùng `(battle_id, question_id)` & chặn rapid-guess `<1800ms`.
  - Godot 4.3: pixel colliders `cafe-main`, Y-sort, ly nước trên bàn, `collision_mask=3`, kẹp bóng thoại `[18..1262]`, ẩn `chat_bar` ngoài `group-study-room`, sửa contrast `disabled`/`focus`, TF4 inline giữ màu nút chọn + giải thích ngay dưới từng ý, sửa `1x²` → `x²`, 0 chữ `Elo`, chuẩn hóa `Bàn Tự Học` vs `Đấu 1v1 · Nhóm`, xuất WebGL2 + `.gz` + đồng bộ Android assets.
  - Game ra Game / App ra App: `CafeGameScreen.tsx` mở thẳng Godot 2D nằm ngang (sửa lỗi ghi đè `window.MindClockHost.emitToNative`); chuyển `Bảng vàng Quán Học` sang `ProfileScreen.tsx` (`Danh hiệu`) & `MeGuestScreen.dart` (`Huy hiệu`); dọn dashboard bloat trong `CafeHubScreen.dart`; thêm TF4 inline trên `AiPracticeAndTutorScreen.tsx` và `diagnostic_practice_sheet.dart`; nâng bản `2027.01.03-t224` & `0.5.1+8` (`95894314` bytes).
- **File/code/docs thay đổi:** xem commit `d573e04` trên `main` và [DONE.md](../../DONE.md).
- **Test đã chạy:** xem [tests.md](tests.md) — `ios_web_api` `3/3`, `api` SQLite `7/7`, Godot headless PASS, Web PWA `TSC=0 VITEST=0 BUILD=0` (`20/20`, `67/67`), Flutter `analyze=0` & widget tests `7/7`, APK `0.5.1+8` (`95894314` B), Chrome CDP (`consoleErrors: []`, `swErrors: []`, `ws403: []`, `http405: []`, `overflowX: false`, `bannedHit: null`), live VPS `dell` healthy.
- **Test chưa chạy/giới hạn:** Kiểm tra cài đặt APK vật lý qua `adb` trên điện thoại Android thật; probe CLI ngoài mạng tới `/godot-cafe/index.html`, `/sw.js`, `/ws/realtime` bị Cloudflare managed challenge (`Just a moment...` / `403`), đã xác minh trực tiếp trên origin `18088` & `18010`.
- **Rủi ro còn lại:** Nếu cần client CLI/mobile WS kết nối trực tiếp không qua challenge, cấu hình Cloudflare WAF bypass riêng cho `/ws/realtime` & `/sw.js` trên dashboard Cloudflare.
- **Điểm tiếp tục chính xác:** Toàn bộ mục `T224` đã xong; bước kế tiếp khi người dùng muốn mở rộng là kiểm thử thiết bị Android thật (`0.5.1+8`) và tối ưu gameplay combat riêng trong `group-study-room` (`Đấu 1v1`).
- **Git:** `main`, commit code `d573e04` (đã push `origin/main`).
- **Quyết định phải xin người phụ trách:** Không có (tùy chọn mở WAF rule Cloudflare cho `/ws/realtime` nếu cần).
