# T141 — Sửa Tràn/Cắt Chữ Form Tạo Phòng, Gộp Chọn Đồng Hồ Còn 3 Trường Gọn, Nâng Vùng Bấm Đánh Boss >= 48dp, Đồng Bộ Bảng Màu Game Cafe & Thêm Hiệu Ứng Động Theo Môn Cho Boss

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Sửa triệt để lỗi tràn/cắt chữ (Clipped Text) ở form Tạo phòng học:** Đảm bảo padding ngang rộng rãi (`>= 20dp`), bố cục dọc thoáng và `maxLines` + `TextOverflow.ellipsis` để không bao giờ bị cắt mất chữ cái đầu các nhãn (*"Chế độ phòng"*, *"Môn học"*, *"Thời lượng đồng hồ"*, *"Mục tiêu buổi học"*).
  2. **Gộp bước chọn Đồng hồ (xóa trùng lặp):** Gỡ bỏ hoàn toàn mục `"Chọn Item Đồng hồ đặt trên bàn"` khỏi form Tạo phòng; chỉ giữ đúng **3 trường gọn gàng**: `[Chế độ phòng + Môn học]` → `[Thời lượng (25p / 45p / 60p)]` → `[Mục tiêu buổi học]` (tự ánh xạ skin đồng hồ tương ứng theo thời lượng).
  3. **Nâng vùng bấm Đánh Boss (`>= 48dp`, giãn cách `>= 10dp`) + Đồng bộ màu sắc Game Cafe + Hiệu ứng động riêng cho từng Boss môn học:**
     - Các nút chọn đáp án A, B, C, D và nút gửi câu trả lời đạt chiều cao tối thiểu `48dp` và khoảng cách tối thiểu `10dp` trên cả Flutter (`cafe_in_game_overlays.dart`, `cafe_playable_canvas.dart`) lẫn Godot (`cafe_main_controller.gd`).
     - Đồng bộ toàn bộ bảng màu UI Tạo phòng & Đánh Boss về bảng màu **MindClock Cafe Gỗ Sồi Trầm – Vàng Đồng – Ngọc Bích** (`#1D1510`, `#2E2219`, `#F4B95F`, `#166E64`, `#FDF6E9`), xóa bỏ màu tím/xanh lạnh lạc tông.
     - Thêm hiệu ứng hoạt ảnh sống động riêng cho **Boss từng môn** (thay cho trạng thái đứng đơ cùng 1 ảnh tĩnh): animation nhấp nhô/hít thở + vầng hào quang nguyên tố phát sáng/xoay theo màu môn + hiệu ứng `cast`/`idle` từ sprite nhân vật môn học + rung/lóe sáng khi trúng đòn hoặc phản đòn.
- **Source refs:** `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`, `app/lib/ui/features/cafe/views/cafe_in_game_overlays.dart`, `game_godot/scripts/cafe_main_controller.gd`, `game_godot/scripts/live_boss_raid_stage.gd`, `app/test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`, `app/test/t141_room_setup_and_boss_touch_targets_test.dart`, `game_godot/tests/test_cafe_headless.gd`.
- **Điểm tiếp tục:** Xem `handoff.md`.
