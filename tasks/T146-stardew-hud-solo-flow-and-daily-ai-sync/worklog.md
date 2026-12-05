# Nhật ký công việc T146

- `2026-12-05`: Khởi tạo `T146` từ mẫu chuẩn.
- `2026-12-05`: Cài đặt `sync_daily_curriculum_with_ai_if_needed` (1x/day cache `daily_curriculum_sync/{YYYY-MM-DD}_{grade}_{subject}`), gỡ nhãn Bloom khỏi `question_generator.py`, `morning_deck_service.py`, `gemini_service.py`, bổ sung `pick_random_challenge_angle`, `pytest` 37/37 xanh.
- `2026-12-05`: Nâng cấp Godot 4.3 (`cafe_main_controller.gd`, `player_controller.gd`, `npc_actor.gd`, `cafe_state.gd`): Stardew HUD góc phải trên, pill phòng góc trái trên, hotbar đáy gọn, tự đóng `focus_room_panel` khi đếm giờ, NPC tiếp cận & kiểm tra khi Nghỉ 5p / Tạm dừng (phạt 5 Xu hoặc làm phiền quanh bàn), sửa tư thế ngồi + dời đồng hồ/ly/NameTag, nâng cấp Floating Joystick. Kiểm chứng visual OpenGL 3.3 phát hiện `boss_hud` đè `bottom_hotbar` -> đã dời `boss_hud` lên `-242..-64` và xác nhận hết chồng chéo.
- `2026-12-05`: Chạy `last30days --quick --emit=compact` (Reddit HTTP 403 trên mạng hiện tại / HN 0 kết quả -> bổ sung WebSearch về Focus Friend / cozy gamified apps) và hoàn thiện `content-matrix-2026-12-05.md`. Rebuild Docker `api-api-1` & đang hoàn tất APK release.
