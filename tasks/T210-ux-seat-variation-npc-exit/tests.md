# Kiểm thử — T210

| ID | Liên kết AC | Kịch bản | Kết quả thực/ngày |
| --- | --- | --- | --- |
| TC-01 | AC-01 | GPU capture `t210_variation_table.png` (`y = x³ − 3x`) | PASS (2026-12-28): `−2` tách sạch khỏi viền đáy, `2` rõ nét |
| TC-02 | AC-02 | GPU capture `t210_solo_seat.png` | PASS (2026-12-28): nhân vật ngồi chính giữa ghế gỗ sau bàn học |
| TC-03 | AC-03 | Headless `_local_smart_npc_reply("thay-kien-toan", "Toán", "tính nguyên hàm")` | PASS (2026-12-28): `GODOT_HEADLESS_TEST_PASS` |
| TC-04 | AC-04 | `vitest` + `tsc -b` + `vite build` | PASS (2026-12-28): `13/13` files (`38/38` tests), build `2.42s` |
