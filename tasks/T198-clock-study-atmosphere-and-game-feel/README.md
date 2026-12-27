# T198 — Không khí đồng hồ sinh học & Mặt đồng hồ cơ mini trong Godot

- **Trạng thái:** `done`
- **Mục tiêu:** Làm nổi bật bản sắc **"Đồng Hồ + Học Tập"** đặc trưng của MindClock ngay trong không gian Quán Học Bình Minh: (1) ánh sáng phòng đổi nhẹ theo giờ thật trong ngày (`alpha <= 0.14`, giữ tương phản dễ đọc); (2) mặt đồng hồ cơ mini `28×28` trên thẻ góc phải đếm vòng tập trung/nghỉ; (3) nhãn khung giờ tự nhiên bằng tiếng Việt, tôn trọng `reduce_motion`.
- **Nguồn yêu cầu:** Yêu cầu `/goal` ngày `28/12/2026`.
- **Chủ sở hữu/reviewer:** AI Agent + User review.
- **Phạm vi file dự kiến:** `game_godot/scripts/cafe_state.gd`, `game_godot/scripts/cafe_main_controller.gd`, `game_godot/tests/test_cafe_headless.gd`, `tasks/T198-clock-study-atmosphere-and-game-feel/*`.
- **Liên quan:** `T197-godot-rank-ledger-sync-and-wave-circuit`.
- **Source refs đã đọc:** `game_godot/scripts/cafe_main_controller.gd:1439-1485`, `1675-1790`, `2843-2905`.
- **Điểm tiếp tục:** chuyển sang `tasks/T199-api-daily-quest-sync-and-final-audit/`.

## Cổng trước coding
- [x] Đã xác nhận `chill_ambiance_canvas` vẽ nắng xiên/đèn bàn và `sw_row2` chứa `lbl_stardew_clock`.
- [x] `spec.md`, `plan.md`, `tests.md`, `worklog.md`, `handoff.md` tạo đủ trước khi sửa code.

## Cổng kết thúc
- [x] AC-01, AC-02, AC-03 đạt và có test headless + GPU capture xác nhận trực quan.
- [x] Export WebGL2 + gzip (`index.pck.gz` 10,892,583 bytes) hoàn tất và sạch lỗi.
- [x] `check_task_records.py` + commit/push `T198`.
