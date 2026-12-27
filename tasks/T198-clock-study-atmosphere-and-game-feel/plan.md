# Kế hoạch thực hiện — T198

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Thêm `debug_hour_override` & `circadian_tint_for_hour()` trong `cafe_state.gd` | Trả 4 pha, alpha `<= 0.14` | [x] |
| 2 | Thêm ánh sáng sinh học nhẹ vào `_draw_chill_study_ambiance()`, tạo `_focus_clock_dial` trong `sw_row2` và nối redraw khi tick ở `cafe_main_controller.gd` | Không tràn HUD, không lỗi | [x] |
| 3 | Thêm TC-01/02/03 vào `test_cafe_headless.gd`, chạy test + chụp GPU ảnh phòng học/dial | `GODOT_HEADLESS_TEST_PASS` & kiểm ảnh bằng `read_file` | [x] |
| 4 | Export WebGL2 + gzip (`index.pck.gz`) | Build xanh, kích thước hợp lệ | [x] |
| 5 | Cập nhật `T198` docs, `check_task_records.py`, commit/push `T198` | Push verified trên `origin/main` | [x] |
