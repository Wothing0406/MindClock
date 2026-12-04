# Bàn giao nhiệm vụ — T131

- **Trạng thái cuối:** `done`
- **Đã làm:**
  1. Dựng **Sảnh Chờ (`lobby_modal`)** hiển thị đầu tiên khi vào thế giới Godot 4.3: lưới chọn 14 nhân vật có hình sprite thật + tên môn tiếng Việt chuẩn và hàng chọn Kênh Quán (`#01 Sôi nổi`, `#02 Yên tĩnh`, `Kênh Bạn Bè`).
  2. Dựng `CafeWorldHub` trên FastAPI (`GET /v1/cafe/channels`, `POST /v1/cafe/channels/join`, `WS /v1/cafe/ws/{channel_id}`): tự tách kênh ở trần `24` người/kênh, đồng bộ vị trí `10Hz`, bong bóng chat, kết bạn/mời bàn và định tuyến `voice_signal` chỉ trong bán kính gần `<= 220px` (tối đa `6` người).
  3. Dựng `PeerActor` (`peer_actor.gd`), bong bóng thoại trên đầu (`player_controller.gd` & `peer_actor.gd`), bảng thao tác khi chạm người chơi (`Kết bạn` · `Mời chung bàn` · `Nhắn riêng` · `Mute`) và nút `Mic Bàn học` (mặc định tắt).
  4. Khai báo `RECORD_AUDIO` + `MODIFY_AUDIO_SETTINGS` trong `AndroidManifest.xml`, xin quyền runtime trong `MainActivity.kt` qua `com.mindclock.app/mic_permission`, và chỉ cấp `RESOURCE_AUDIO_CAPTURE` cho origin nội bộ `cafe.mindclock.local` trong `GodotCafePlatformView.kt`.
- **Test đã chạy (04/12/2026 — Windows 11):**
  - `pytest services/api/tests/test_t131_cafe_world_channels_ws.py`: `2 passed`
  - Godot 4.3 `--headless res://tests/test_runner.tscn`: `GODOT_HEADLESS_TEST_PASS coins=65 stage=2 channel=channel_02 hero=gia-huy`
  - `flutter test test/t131_lobby_channels_and_mic_bridge_test.dart`: PASS
- **Điểm tiếp tục chính xác:** Chuyển sang **Chặng 3 (`T132`)**: NPC AI dùng khung asset vẽ thật (`dialogue-box-frame.png`, `menu-order-board-frame.png`, `boss-hud-frame.png`, `stage-clear-frame.png`), Vietsub chạy chữ gõ nhịp + chuông/blip âm thanh và giọng đọc TTS tự nhiên.
- **Git:** Nhánh `main`, commit `4ecc746` đã push lên `origin/main`.
