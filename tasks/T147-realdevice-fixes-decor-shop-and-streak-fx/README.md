# T147 — Vá Lỗi Lõi Real-Device (Wall-Clock Timer, Khóa Lách Break Check, Sync Ví), Shop Decor Phòng Solo Lưu Bền, Thẻ Bảo Lưu Chuỗi & Hiệu Ứng Giữ Chuỗi

- **Trạng thái:** `done`
- **Mục tiêu:** Vá các lỗ hổng vận hành thực tế (`wall-clock` đếm giờ chống bóp FPS nền WebView, tự bật kiểm tra lúc `00:00`, chặn lách nút `Đóng` khi `break_check`, đồng bộ `-5 Xu` phạt về Flutter/Backend, warmup AI `05:00` sáng), đồng thời bổ sung Meta-Game giữ chân: **Shop Decor Phòng Solo lưu bền**, **Thẻ Bảo Lưu Chuỗi (`45 Xu`)** và **Hiệu ứng Ngọn lửa Chuỗi động** trên cả Godot lẫn Flutter.
- **Nguồn yêu cầu:** User review `/ponytail /content-matrix`, ngày `05/12/2026`.
- **Phạm vi file dự kiến:**
  - `services/api/app/services/wallet_service.py`, `services/api/app/services/question_generator.py`, `services/api/app/main.py`
  - `app/lib/domain/models/cafe_pact_quest_models.dart`
  - `app/lib/ui/core/widgets/mindclock_streak_badge.dart`
  - `app/lib/ui/features/guest_shell/view_models/guest_workspace_view_model.dart`
  - `app/lib/ui/features/personal_flow/view_models/personal_flow_view_model.dart`
  - `app/lib/ui/features/cafe/views/godot_cafe_fullscreen_host.dart`
  - `app/lib/ui/features/guest_shell/views/today_screen.dart`
  - `game_godot/scripts/cafe_state.gd`, `game_godot/scripts/cafe_main_controller.gd`, `game_godot/tests/test_cafe_headless.gd`
  - `services/api/tests/test_t147_warmup_and_wallet_shield.py`, `app/test/t147_decor_streak_shield_test.dart`
  - `content-matrix-2026-12-05.md`, `docs/00-start/01-hien-trang.md`

## Cổng trước coding

- [x] Đã rà Camera & Mic thực tế trong repo (`CameraBridgeHandler.kt`, `StudySpeechBridgeHandler.kt`, `GodotCafePlatformView.kt`, `cafe_world_hub.py`).
- [x] Đã kiểm tra test `wallet_service` trước khi đồng nhất giá Khiên Chuỗi `45 Xu`.
- [x] `spec.md`, `plan.md`, `tests.md` đầy đủ.

## Cổng kết thúc

- [x] Acceptance `AC-01..AC-06` đạt & có test xanh.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` ghi lệnh thực, kết quả thực, ngày/môi trường.
- [x] `01-hien-trang.md`, `content-matrix-2026-12-05.md` và `handoff.md` cập nhật đầy đủ.
