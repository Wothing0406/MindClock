# Kế hoạch và kết quả kiểm thử — T198

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Gọi `circadian_tint_for_hour(h)` với `h ∈ {6, 12, 18, 22}` | Trả `dawn`, `day`, `dusk`, `night`, tất cả `color.a <= 0.14` | Godot `test_runner.tscn` | PASS (2026-12-28) |
| TC-02 | AC-02 | Kiểm tra `_focus_clock_dial` visible & redraw khi `burn_remaining_seconds` đổi | Kích thước `>= 26px`, redraw mượt, 0 lỗi | Godot `test_runner.tscn` | PASS (2026-12-28) |
| TC-03 | AC-03 | Chụp GPU `t198_cafe_dial_dusk.png` & `t198_solo_dial_dawn.png` | Ánh sáng dịu, mặt đồng hồ sắc nét, HUD dễ đọc | RTX 3050 `1280x720` | PASS (2026-12-28) |

Export WebGL2 + gzip: `index.js.gz` (84,512 B), `index.pck.gz` (10,892,583 B), `index.wasm.gz` (8,022,315 B).
