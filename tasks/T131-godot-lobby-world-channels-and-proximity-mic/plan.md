# Kế hoạch thực hiện — T131 (Chặng 2)

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Khởi tạo hồ sơ `T131` và cập nhật `docs/02-engineering/09-phong-hoc-realtime.md` về World Channel Sharding 24 người/kênh & Proximity Mic | `check_task_records.py` & `check_docs_links.py` PASS | [x] |
| 2 | Xây dựng `services/api/app/services/cafe_world_hub.py` và gắn route `GET /v1/cafe/channels`, `POST /v1/cafe/channels/join`, `WS /v1/cafe/ws/{channel_id}` vào FastAPI (`v1.py`) | `pytest test_t131_cafe_world_channels_ws.py` PASS (sharding >24, chat bubble, proximity voice routing) | [x] |
| 3 | Bổ sung `RECORD_AUDIO` + `MODIFY_AUDIO_SETTINGS` vào `AndroidManifest.xml`, xử lý runtime permission trong `MainActivity.kt`, kiểm soát `WebChromeClient.onPermissionRequest` trong `GodotCafePlatformView.kt`, nối `GodotCafeFullscreenHost` | `flutter test t131_lobby_channels_and_mic_bridge_test.dart` PASS | [x] |
| 4 | Xây dựng `peer_actor.gd`, Bong bóng Chat trên `player_controller.gd` & `peer_actor.gd`, Sảnh Chờ `lobby_modal` (Chọn Nhân vật + Chọn Kênh), `WebSocketPeer` trong `cafe_state.gd`, Menu Kết bạn/Mute và nút `Mic Bàn học` trong `cafe_main_controller.gd` | Godot 4.3 headless test (`test_cafe_headless.gd`) PASS 0 script error | [x] |
| 5 | Chạy kiểm thử toàn diện `T131`, cập nhật `tests.md` + `handoff.md`, commit & push `T131` lên `origin/main` | Commit `T131` xuất hiện trên `origin/main` | [x] |
