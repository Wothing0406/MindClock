# Bàn giao nhiệm vụ — T197

- **Trạng thái cuối:** `done`
- **Thay đổi:** `game_godot/scripts/cafe_state.gd` (ledger `idempotency_key`, `synced_ledger_keys`, `build_rank_ledger_sync_payload()`, `mark_rank_ledger_synced()`, dynamic Physics RLC `wave_circuit` slot), `game_godot/scripts/cafe_main_controller.gd` (`_ledger_sync_http`, `sync_rank_ledger_to_api()`, offline detect + renderer `wave_circuit`), `game_godot/tests/test_cafe_headless.gd` (TC-01/02/03).
- **Test đã chạy:** `Godot_v4.3-stable_win64_console.exe --path game_godot res://tests/test_runner.tscn --quit-after 3000` (2026-12-28, RTX 3050 6GB): `GODOT_HEADLESS_TEST_PASS coins=51 practiced=9 room=MC-8899 zone=cafe-main hero=gia-huy`. Ảnh `t197_wave_circuit.png` đã kiểm trực quan bằng `read_file`.
- **Rủi ro / Chưa chạy:** chưa chạy `sync_rank_ledger_to_api()` với backend online có JWT thật (đã kiểm contract JSON khớp `RankLedgerSyncBatchIn`). Build WebGL2 + gzip sẽ chạy 1 lần ở cuối `T198`.
- **Điểm tiếp tục chính xác:** tạo và thực hiện `tasks/T198-clock-study-atmosphere-and-game-feel/`.
