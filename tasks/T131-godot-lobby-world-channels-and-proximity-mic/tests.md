# Kế hoạch và kết quả kiểm thử — T131

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Khởi chạy `main_game.tscn` trong Godot 4.3 headless: xác minh `lobby_modal` mở đầu tiên, Mic mặc định tắt (`false`), chọn nhân vật `gia-huy` + chọn kênh `channel_02` rồi bấm vào quán đóng Sảnh Chờ | `GODOT_HEADLESS_TEST_PASS coins=65 stage=2 channel=channel_02 hero=gia-huy`, 0 lỗi GDScript | Godot 4.3 `--headless` (`test_runner.tscn`) | **PASS** (04/12/2026) |
| TC-02 | AC-02 | Kết nối 25 client vào `/v1/cafe/channels/join` & 3 client vào `WS /v1/cafe/ws/channel_02`: xác minh người thứ 25 tự động tách sang `channel_02`; gói `voice_signal` chỉ tới người trong tầm `<= 220px` (không gửi tới người đứng xa `>670px`) | Sharding 24 người/kênh & lọc khoảng cách voice chính xác (`2 passed`) | `pytest` (`test_t131_cafe_world_channels_ws.py`) | **PASS** (04/12/2026) |
| TC-03 | AC-03 | Gửi chat trong Godot & qua WS: bong bóng thoại hiện trên đầu nhân vật (`active_bubble_text`); Mute chặn chat & voice từ người đó nhưng vẫn nhận lời mời kết bạn từ người khác | Bong bóng thoại & Mute hoạt động đúng | `pytest` + Godot 4.3 headless | **PASS** (04/12/2026) |
| TC-04 | AC-04 | `AndroidManifest.xml` có `RECORD_AUDIO` + `MODIFY_AUDIO_SETTINGS`; `com.mindclock.app/mic_permission` kiểm tra và xin quyền đúng lúc dùng | Cầu nối quyền Mic Android ↔ Flutter ↔ Godot chính xác | `flutter test` (`t131_lobby_channels_and_mic_bridge_test.dart`) | **PASS** (04/12/2026) |
