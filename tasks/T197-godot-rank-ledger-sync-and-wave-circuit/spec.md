# Đặc tả nhiệm vụ — T197

## Vấn đề và kết quả mong muốn
1. Migration `0022` và API `POST /v1/sync/rank-ledger` đã chạy backend nhưng Godot mới chỉ ghi cục bộ `user://match_ledger.jsonl`, chưa có hàm tạo batch idempotent và gửi đồng bộ khi có mạng + token.
2. Backend `diagram_spec_service.py` đã sinh `diagramSpec.kind = "wave_circuit"` (mạch RLC nối tiếp), nhưng Godot `_draw_quiz_diagram_canvas()` chưa có nhánh vẽ cho `wave_circuit`.

## Phạm vi
- **Trong phạm vi:** `cafe_state.gd` (build payload + track synced keys + save/load meta), `cafe_main_controller.gd` (non-blocking POST sync helper + `wave_circuit` vector renderer + offline auto-detect), `test_cafe_headless.gd`.
- **Ngoài phạm vi:** thay đổi schema migration `0022`, deploy VPS, chạm quota Gemini.

## Yêu cầu kiểm chứng được
| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Khi `user://match_ledger.jsonl` có bản ghi chưa đồng bộ | `build_rank_ledger_sync_payload()` chỉ trả tối đa `max_entries` bản ghi chưa nằm trong `synced_ledger_keys`, đúng schema `/v1/sync/rank-ledger`; gọi `mark_rank_ledger_synced(keys)` xong lần sau trả mảng rỗng | TC-01 |
| AC-02 | Khi offline hoặc không có `api_base`/token | `sync_rank_ledger_to_api()` trả sớm an toàn, không lỗi runtime, không mất dữ liệu trong `match_ledger.jsonl` | TC-02 |
| AC-03 | Khi câu hỏi Vật lí có `wave_circuit` / `"mạch RLC nối tiếp"` | Godot vẽ rõ sơ đồ `R – L – C` nối tiếp với nhãn `rTex`/`uTex` đúng đề, 0 lỗi runtime | TC-03 |
