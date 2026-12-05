# T144 — Sửa Logic Mời Đồng Đội Thật, Gọn Đồng Hồ Phòng Học, Lọc NPC Đúng Phòng/Đúng Môn & Chuẩn Hóa Tỉ Lệ Phòng Solo

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Sửa lỗi Tổ Đội Co-op tự chèn sẵn 2–3 Bot dù chưa mời ai:** Mặc định mở Sảnh Tổ Đội ở **Đánh Đơn (Solo 1)** hoặc các slot **Chờ bạn bè nhập mã**; đồng đội AI (`Gia Huy`, `Linh Bạn Học`, `Minh Khôi`) chỉ được thêm khi người dùng chủ động bật nút `+ Ghép AI Đồng hành`, kèm nhãn `[AI]` / `[AI Đồng hành]` rõ ràng, và chuyển thẻ `raid_lobby_modal` về chuẩn `CafeStudyPalette` (`Midnight Study Indigo` + `Study Teal`).
  2. **Xóa logic đồng hồ dư thừa & làm sạch HUD Phòng Solo:** Khi đã có **Đồng hồ Pixel đặt ngay trên bàn học**, ẩn pill đồng hồ trùng trên top-bar (`#hud-timer-mini`) và thu gọn `#inroom-clock-widget` thành thanh thao tác nhỏ ở đáy trái (không lặp icon/số giờ đè lên kệ sách).
  3. **Mỗi phòng có NPC đúng vai trò & theo đúng môn đã chọn:** Trong `Phòng Solo`, khi người học chọn **1 môn** (VD `Toán` hoặc `Hóa học`), chỉ xuất hiện **đúng 1 Cố vấn của môn đó** trên cả Godot, Flutter và Web (`portal.js`).
  4. **Chuẩn hóa tỉ lệ & bố cục Phòng Solo (`solo-study-room`):** Gỡ bỏ prop bàn tròn/tủ/jukebox đè chồng lên nền phòng đã vẽ sẵn trên Web/Godot/Flutter, đặt Đồng hồ Pixel & Ly nước khớp đúng mặt bàn học chữ nhật, đặt mặc định Camera Toàn Cảnh `1.0x` & kẹp nhãn cổng hai mép trái/phải không bị cắt chữ.
- **Source refs:** `game_godot/scripts/{cafe_state.gd, cafe_main_controller.gd}`, `game_godot/tests/test_cafe_headless.gd`, `app/lib/ui/features/cafe/views/{cafe_in_game_overlays.dart, cafe_playable_canvas.dart}`, `app/test/{t138_rpg_battle_team_pvp_and_persona_test.dart, t144_solo_room_and_party_opt_in_test.dart}`, `services/api/app/web/{index.html, portal.css, portal.js}`.
- **Điểm tiếp tục:** Đã hoàn tất 4/4 bước, kiểm thử & build APK release + rebuild Docker `api-api-1`.
