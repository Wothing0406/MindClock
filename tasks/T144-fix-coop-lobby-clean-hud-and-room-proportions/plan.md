# Kế hoạch thực hiện — T144

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Sửa logic Sảnh Tổ Đội ở Godot (`cafe_state.gd`, `cafe_main_controller.gd`) & Flutter (`cafe_in_game_overlays.dart`): mặc định Solo 1, slot trống chờ bạn thật, nút `+ Ghép AI Đồng hành` opt-in & nhãn `[AI]`/`[AI Đồng hành]`, chuyển thẻ Lobby sang Midnight Indigo | Không tự chèn bot chưa mời; test `t138`/`t144` & `test_runner.tscn` đạt | [x] |
| 2 | Dọn logic đồng hồ dư, lọc 1 NPC theo đúng môn trong Phòng Solo, sửa tỉ lệ/prop đè bàn & chống cắt nhãn cổng trên Web (`index.html`, `portal.css`, `portal.js`) + Godot (`cafe_main_controller.gd`) + Flutter (`cafe_playable_canvas.dart`) | Chỉ 1 đồng hồ trên bàn khi ở phòng học, 1 NPC đúng môn trong Phòng Solo, 0 prop đè bàn | [x] |
| 3 | Cập nhật/thêm unit + widget tests (`t144_solo_room_and_party_opt_in_test.dart`, `t138`, `test_cafe_headless.gd` + `pytest` + `node --check`), chạy toàn bộ test & chụp ảnh OpenGL 3.3 xác minh trực quan | `flutter analyze` `0 issues`, mọi test & Godot capture sạch đẹp | [x] |
| 4 | Build APK release `dist/apk/mindclock-release.apk` + `mindclock-android.apk`, rebuild container `api-api-1`, cập nhật `01-hien-trang.md` & hồ sơ `T144`, chạy checks & push `origin/main` | APK & web live mới nhất, checks pass, SHA ghi trên remote | [x] |
