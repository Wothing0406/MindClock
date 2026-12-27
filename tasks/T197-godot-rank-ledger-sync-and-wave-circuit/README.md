# T197 — Đồng bộ `match_ledger.jsonl` → `/v1/sync/rank-ledger` & Thêm hình `wave_circuit` trong Godot

- **Trạng thái:** `done`
- **Mục tiêu:** Đóng 2 khoảng trống thực tế giữa Backend và Godot: (1) tự động đồng bộ idempotent sổ cái trận đấu `user://match_ledger.jsonl` lên `POST /v1/sync/rank-ledger` (an toàn offline); (2) bổ sung bộ vẽ mạch RLC xoay chiều nối tiếp `wave_circuit` trong Godot khớp 100% `diagram_spec_service.py`.
- **Nguồn yêu cầu:** Yêu cầu `/goal` ngày `28/12/2026`.
- **Chủ sở hữu/reviewer:** AI Agent + User review.
- **Phạm vi file dự kiến:** `game_godot/scripts/cafe_state.gd`, `game_godot/scripts/cafe_main_controller.gd`, `game_godot/tests/test_cafe_headless.gd`, `tasks/T197-godot-rank-ledger-sync-and-wave-circuit/*`.
- **Liên quan:** `T196-hoa-ly-sql-ai-and-diagram-parity`, migration `0022` (`c319854`).
- **Source refs đã đọc:** `services/api/app/routes/v1.py:6589-6645`, `services/api/app/services/diagram_spec_service.py:392-425`, `game_godot/scripts/cafe_state.gd:1360-1655`, `game_godot/scripts/cafe_main_controller.gd:4697-5460`.
- **Điểm tiếp tục:** chuyển sang `tasks/T198-clock-study-atmosphere-and-game-feel/`.

## Cổng trước coding
- [x] Đã đọc API `/v1/sync/rank-ledger` và schema batch payload.
- [x] Đã xác nhận `wave_circuit` có bên API (`diagram_spec_service.py`) nhưng thiếu renderer trong Godot.
- [x] `spec.md`, `plan.md`, `tests.md` đã tạo đủ trước khi sửa code.

## Cổng kết thúc
- [x] AC-01, AC-02, AC-03 đạt và có test headless + GPU capture xác nhận.
- [x] `plan.md` & `tests.md` cập nhật đầy đủ.
- [x] `check_task_records.py` + commit/push `T197` (WebGL2 export + gzip chạy gộp cuối `T198` để tránh export 2 lần liên tiếp).
