# Kế hoạch thực hiện — T139

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Tạo hồ sơ `T139` và sinh sprite **Đại Boss Khổng Lồ 16-Bit (`titan-raid-boss.png`)** tách nền RGBA chuẩn nearest-neighbor bằng Python Pillow | File PNG RGBA `384×384` sạch viền, không còn nền xanh, đưa vào `app/assets/cafe_v2/bosses/` & `game_godot/assets/cafe_v2/bosses/` | [x] |
| 2 | Xây dựng Sân Khấu Đánh Boss Trực Tiếp Trên Bản Đồ (`live_boss_raid_stage.gd` + `cafe_main_controller.gd`): spawn Đại Boss Khổng Lồ + 1–4 nhân vật Tổ đội bao quanh (có thanh HP/MP mini trên đầu), vòng lửa dung nham isometric, vòng cảnh báo đỏ AoE, tia sáng liên kích / lao chém / sóng chấn động phản đòn / chữ sát thương bay 16-bit | Chạy mượt ở 60 FPS, thấy rõ cả đòn ta đánh Boss lẫn đòn Boss đánh trúng ta | [x] |
| 3 | Xây dựng **Bottom Battle Question Dock** (`y = 482..713`) hỗ trợ đủ 3 Phần QĐ 764 (`MCQ 2x2`, `Đúng/Sai a-d`, `Trả lời ngắn`), nút `[Lướt Né / Khiên Đỡ Vòng Đỏ]`, `[Tuyệt Kỹ 100 MP]` và `[Mở rộng đề]` mà không che sân đấu | Sân đấu 70% phía trên hoàn toàn thông thoáng trong suốt trận đánh | [x] |
| 4 | Nâng cấp `CafeRpgBattleAndTeamPvpDialog` trên Flutter hiển thị Sân Đấu Trực Quan (`raid-live-arena-stage`: Đại Boss + Tổ đội + Vòng AoE + Nút Lướt Né + Banner FX) phía trên và khung câu hỏi gọn phía dưới | `flutter analyze --no-pub` `0 issues`, widget tests `2/2 PASS` | [x] |
| 5 | Chụp bộ 4 ảnh OpenGL 3.3 thực tế (`1280×720`), kiểm tra 2 vòng sắc nét, chạy test backend + Godot + Flutter + Gradle, build APK và push `origin/main` | Ảnh khớp đúng tinh thần MMORPG 16-bit giải đề thực chiến, toàn bộ test xanh | [x] |
