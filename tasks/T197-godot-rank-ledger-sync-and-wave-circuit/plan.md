# Kế hoạch thực hiện — T197

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Đọc contract `RankLedgerSyncBatchIn` (`services/api/app/routes/v1.py`) & `cafe_state.gd` ledger | Khớp 100% tên field JSON | [x] |
| 2 | Thêm `synced_ledger_keys`, `build_rank_ledger_sync_payload()`, `mark_rank_ledger_synced()`, slot `ly_slot == 4` (`wave_circuit`) trong `cafe_state.gd` | Persist trong `mindclock_cafe_meta.cfg` | [x] |
| 3 | Thêm `sync_rank_ledger_to_api()` (offline-safe) & renderer `wave_circuit` trong `cafe_main_controller.gd` | 0 lỗi parse/runtime | [x] |
| 4 | Thêm assertion trong `test_cafe_headless.gd` + GPU capture `t197_wave_circuit.png` & chỉnh vị trí nhãn `u` | `GODOT_HEADLESS_TEST_PASS` & ảnh rõ | [x] |
| 5 | Rà diff, `check_task_records.py`, commit/push `T197` | Push verified trên `origin/main` | [x] |
