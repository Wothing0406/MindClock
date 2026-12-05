# Kế hoạch thực hiện — T143

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Audit toàn bộ mã màu hiện tại ở Flutter `app/lib/ui/features/cafe/` và Godot `cafe_main_controller.gd` đối chiếu `MindClockTheme` | Danh sách đầy đủ điểm cần thay thế | [x] |
| 2 | Tạo `app/lib/ui/features/cafe/cafe_palette.dart` và tái cấu trúc màu toàn bộ `cafe_hub_screen.dart`, `cafe_landscape_game_screen.dart`, `cafe_in_game_overlays.dart`, `cafe_playable_canvas.dart`, `godot_cafe_fullscreen_host.dart` theo bảng màu Học tập MindClock (`Midnight Study Indigo` + `Notebook Paper` + `Study Teal` + `Sunrise Gold`) | 0 màu nâu đục / tím tối rời rạc còn sót; giữ nguyên `>= 48dp` touch target & 3 trường tạo phòng | [x] |
| 3 | Tái cấu trúc bảng màu Godot `cafe_main_controller.gd` khớp 1:1 với `CafeStudyPalette` (Top bar, Solo Study Panel, Lobby Modal, Boss HUD, Live Boss Paper Dock, NPC Dialogue, Menu Order, Quiz/Review Modals) + cắt gọn label top bar trận Boss | Toàn bộ UI Godot thống nhất một hệ màu Indigo-Teal-Paper dịu mắt | [x] |
| 4 | Cập nhật `t141` & tạo `t143_study_palette_consistency_test.dart`, chạy `flutter analyze`, `flutter test`, `build_godot_cafe.py` & chụp ảnh OpenGL 3.3 soi từng màn hình | Toàn bộ test pass, ảnh chụp dịu mắt hài hòa trên cả Solo Room, Lobby & Boss Arena | [x] |
| 5 | Build release `dist/apk/mindclock-release.apk`, đồng bộ `mindclock-android.apk`, cập nhật `01-hien-trang.md` & hồ sơ `T143`, chạy checks & push `origin/main` | APK build sạch, live web/APK sẵn sàng, remote đồng bộ | [x] |
