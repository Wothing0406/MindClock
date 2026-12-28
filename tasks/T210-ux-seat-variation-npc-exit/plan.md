# Kế hoạch — T210

| Bước | Việc làm | Trạng thái |
| --- | --- | --- |
| 1 | Sửa `variation_table`, tọa độ ghế Solo (`Vector2(640, 366)`), thoại offline Thầy Kiên trong `cafe_main_controller.gd` | [x] |
| 2 | Thêm nút `Thoát game` (`CafeGameScreen.tsx` + `App.tsx`) và dòng giải thích ngắn (`WellbeingAndReviewPanel.tsx`) | [x] |
| 3 | Chạy Godot test + GPU capture kiểm ảnh trực quan `t210_solo_seat.png` & `t210_variation_table.png` | [x] |
| 4 | Export WebGL2 + gzip (`index.pck.gz` 11,328,535 B), chạy `vitest` + `tsc -b` + `vite build` | [x] |
| 5 | Deploy lên VPS `100.127.204.9`, verify HTTP `200`, commit & push `T210` | [x] |
