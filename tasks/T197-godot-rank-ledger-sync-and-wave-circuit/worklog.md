# Nhật ký làm việc — T197

- **2026-12-28:** Khởi tạo folder task `T197` trước khi sửa code. Kiểm tra contract `RankLedgerSyncBatchIn` (`services/api/app/routes/v1.py:6589-6604`) và spec `wave_circuit` (`services/api/app/services/diagram_spec_service.py:392-425`).
- Bổ sung `synced_ledger_keys`, `idempotency_key`, `build_rank_ledger_sync_payload()`, `mark_rank_ledger_synced()`, và slot Vật lí thứ 5 (`ly_slot == 4`, `wave_circuit`) trong `cafe_state.gd`.
- Bổ sung `_ledger_sync_http`, `sync_rank_ledger_to_api()` (offline-safe, gọi khi kết thúc quiz/PvP), offline detect & renderer vector `wave_circuit` trong `cafe_main_controller.gd`.
- **Lỗi gặp & cách sửa:**
  1. Thư mục capture `captures_t197` chưa tồn tại → tạo trước khi chạy Godot.
  2. Assertion ban đầu đòi `batch2` rỗng hoàn toàn nhưng `user://match_ledger.jsonl` có >50 bản ghi cũ → sửa assertion kiểm tra không có key nào trong `keys_to_mark` bị lặp lại trong `batch2`.
  3. Test gọi sai tên `open_diagnostic_quiz` → đổi thành `open_diagnostic_quiz_session("quick_practice", "VAT_LY")`.
  4. Kiểm ảnh GPU `t197_wave_circuit.png` thấy nhãn `u = 100√2cos(100πt)` đè lên đường dây dưới → nâng lên `bot_y - 8.0` kèm nền kem, chạy lại capture và xác nhận sạch.
