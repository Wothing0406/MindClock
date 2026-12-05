# Bàn giao — T144

- **Trạng thái:** `done`
- **Thay đổi chính:**
  - Sảnh Tổ Đội Săn Boss (`cafe_state.gd`, `cafe_main_controller.gd`, `cafe_in_game_overlays.dart`) mở mặc định ở **Solo 1**; khi chọn `2–4` người hiện slot trống chờ bạn bè thật và chỉ thêm `[AI] Gia Huy / Linh / Khôi` khi người chơi chủ động bấm **`+ Ghép AI Đồng hành`**, đồng thời hoàn tất đổi màu thẻ Lobby sang `Midnight Study Indigo` + `Study Teal`.
  - Làm sạch Phòng Solo (`solo-study-room`) trên Web (`index.html`, `portal.css`, `portal.js`), Godot (`cafe_main_controller.gd`) và Flutter (`cafe_playable_canvas.dart`): ẩn đồng hồ trùng ở góc trên phải khi đồng hồ bàn đang chạy, chỉ hiển thị **1 Cố vấn khớp đúng môn đã chọn**, gỡ prop bàn tròn/tủ/jukebox chèn đè lên ảnh nền `solo-study-room.png`, đặt camera toàn cảnh mặc định `1.0x` và kẹp nhãn cổng không cắt chữ.
- **Kiểm thử (`05/12/2026`):**
  - `flutter analyze --no-pub`: **`No issues found!`** · `flutter test` (`t144`, `t143`, `t142`, `t141`, `t138`, `t137`, `t105`): **`19/19 passed`**.
  - `node --check services/api/app/web/portal.js`: exit `0` · Backend `pytest` (`T137`, `T138`, `T142`): **`8 passed`** · Live container `api-api-1` rebuilt & serving updated `portal.js` / `index.html`.
  - Godot 4.3 `python scripts/build_godot_cafe.py`: **`GODOT_HEADLESS_TEST_PASS`** + WebGL2 **`43.34 MB`** + OpenGL 3.3 visual capture (`t141_01..03.png`).
  - Release APK: `dist/apk/mindclock-release.apk` & `mindclock-android.apk` (`89,788,167` bytes, SHA256 `5244342C13F10D8C482589225302D926A60405EFC4980C3F179A96766A6B68B4`, `https://api.ieltsoasis.site/download/mindclock-android.apk?v=t144` HTTP 200 OK).
- **Điểm tiếp tục:** Đã đồng bộ & push nhánh `main` (`origin/main` SHA triển khai: `d8230fc35e0b19f2f32df04aa63da62a67e00500`).
