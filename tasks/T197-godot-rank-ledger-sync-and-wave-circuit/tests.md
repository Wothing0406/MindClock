# Kế hoạch và kết quả kiểm thử — T197

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Ghi entry ledger `t197_rlc_item`, gọi `build_rank_ledger_sync_payload(50)` → kiểm tra 11 field bắt buộc → `mark_rank_ledger_synced()` → gọi lại | Lần 1 đủ schema `RankLedgerSyncBatchIn`, lần 2 không chứa lại key đã mark | `Godot_v4.3-stable_win64_console.exe res://tests/test_runner.tscn` | PASS (2026-12-28) |
| TC-02 | AC-02 | Gọi `sync_rank_ledger_to_api()` khi `api_base_url` và `auth_token` rỗng | Trả `false`, không throw, giữ nguyên ledger local | `Godot_v4.3-stable_win64_console.exe res://tests/test_runner.tscn` | PASS (2026-12-28) |
| TC-03 | AC-03 | Câu Vật lí `Đoạn mạch RLC nối tiếp có điện trở R = 40 Ω` & render GPU | `_detect_quiz_diagram_kind` trả `"wave_circuit"`; ảnh `t197_wave_circuit.png` rõ `A`, `R = 30 Ω`, `L`, `C`, `B`, nguồn `~`, `u = 100√2cos(100πt)` | RTX 3050 GPU `1280x720` (`MINDCLOCK_CAPTURE_DIR`) | PASS (2026-12-28) |

Ghi chú lệnh cuối: `GODOT_HEADLESS_TEST_PASS coins=51 practiced=9 room=MC-8899 zone=cafe-main hero=gia-huy`.
