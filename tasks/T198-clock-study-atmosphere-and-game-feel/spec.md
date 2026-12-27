# Đặc tả nhiệm vụ — T198

## Vấn đề và kết quả mong muốn
Quán Học Bình Minh đã có đồng hồ đếm ngược chữ (`25:00 · Dừng`), nhưng ánh sáng phòng luôn giống nhau bất kể sáng sớm hay đêm khuya và thiếu một mặt đồng hồ cơ đặc trưng của MindClock. Cần bổ sung lớp không khí sinh học tinh tế (`alpha <= 0.14`) và mặt đồng hồ cơ mini chạy theo tiến độ phiên học thật.

## Phạm vi
- **Trong phạm vi:** `cafe_state.gd` (helper `circadian_tint_for_hour`), `cafe_main_controller.gd` (phủ ánh sáng sinh học nhẹ trong `_draw_chill_study_ambiance` + `_focus_clock_dial` trong `sw_row2` + nhãn pha giờ tự nhiên), `test_cafe_headless.gd`.
- **Ngoài phạm vi:** thay đổi logic báo thức/chuông, backend API, deploy VPS, không thêm từ khóa kỹ thuật hay hiệu ứng lòe loẹt.

## Yêu cầu kiểm chứng được
| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Truyền các mốc giờ `6`, `12`, `18`, `22` | `circadian_tint_for_hour()` trả đúng 4 pha `dawn`/`day`/`dusk`/`night`, nhãn `Bình minh`/`Ban ngày`/`Chiều vàng`/`Đêm yên`, và `color.a <= 0.14` | TC-01 |
| AC-02 | Mở quán & chạy đồng hồ 25p / Nghỉ 5p | `_focus_clock_dial` hiển thị `28×28` trong `sw_row2`, vẽ vòng cung tiến độ và kim phút đồng bộ `burn_remaining_seconds` | TC-02 |
| AC-03 | Đổi `reduce_motion = true` & chụp ảnh GPU phòng Solo / Quán chính | Không lỗi runtime, không che chữ/nút, ảnh GPU đọc rõ | TC-03 |
