# Kế hoạch thực hiện — T141

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Rà soát `cafe_playable_canvas.dart`, `cafe_in_game_overlays.dart`, `cafe_main_controller.gd`, `live_boss_raid_stage.gd` | Xác định chính xác mọi widget tạo phòng và nút/hiệu ứng Boss cần sửa | [x] |
| 2 | Sửa form Tạo phòng học (`_showStudyRoomSetupSheet` trong `cafe_playable_canvas.dart` & `_build_focus_room_pixel_clock_panel` trong `cafe_main_controller.gd`): padding ngang rộng, chống cắt chữ, bỏ `"Item Đồng hồ đặt trên bàn"`, giữ đúng 3 trường gọn và bảng màu Cafe đồng bộ | Mở form ở màn hình hẹp `320dp` hiển thị đủ 3 trường không mất chữ, không có Item Đồng hồ trùng | [x] |
| 3 | Nâng cấp màn hình Đánh Boss (`cafe_in_game_overlays.dart`, `cafe_playable_canvas.dart`, `cafe_main_controller.gd`, `live_boss_raid_stage.gd`): nút đáp án & nút gửi cao `>= 48dp`, giãn cách `>= 10dp`, đồng bộ bảng màu gỗ ấm Cafe RPG, và thêm animation + hào quang nguyên tố riêng từng Boss môn học | Widget test kiểm tra kích thước nút `>= 48dp` & gap `>= 10dp`; Boss các môn có sprite/hào quang động khác nhau | [x] |
| 4 | Xuất Godot WebGL2 (`build_godot_cafe.py`), chạy `flutter analyze`, `flutter test` (`t141` + regression), chụp ảnh OpenGL 3.3 kiểm tra 2 vòng | Toàn bộ test xanh, 0 issues, ảnh kiểm chứng sắc nét đúng vibe | [x] |
| 5 | Đóng gói `dist/apk/mindclock-release.apk`, cập nhật `docs/00-start/01-hien-trang.md`, validate `check_docs_links.py` & `check_task_records.py`, commit & push `origin/main` | APK mới có SHA256, `origin/main` đồng bộ sạch | [x] |
