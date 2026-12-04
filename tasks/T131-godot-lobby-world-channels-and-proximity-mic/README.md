# T131 — Chặng 2: Sảnh Chờ Godot (Popup Chọn Nhân vật & Kênh Quán), World Channel WebSocket, Bong bóng Chat, Kết bạn & Mic Bàn học

- **Trạng thái:** `done`
- **Mục tiêu:** Hiện thực hóa trọn vẹn **Chặng 2/3** đã chốt qua `/grill-me`:
  1. **Sảnh Chờ (Lobby) mở đầu khi vào Game Godot:** Hiển thị ngay **Popup Sảnh Chờ** gồm chọn **Nhân vật đồng hành** (kèm preview sprite & môn sở trường tiếng Việt chuẩn) + chọn **Kênh Quán (`#01`, `#02`, `Kênh Bạn Bè`)** trước khi bước vào thế giới Cafe 2D.
  2. **Kiến trúc Kênh Thế Giới Mở Rộng (`World Channel Sharding` 24 người/kênh + `10Hz` WebSocket):** Backend FastAPI quản lý tự động tách kênh (`GET /v1/cafe/channels`, `POST /v1/cafe/channels/join`, `WS /v1/cafe/ws/{channel_id}`), đồng bộ vị trí `10Hz`, bong bóng chat, mời chung bàn, kết bạn và nhảy sang kênh có bạn bè.
  3. **Bong bóng Chat trên đầu nhân vật & Chạm mở Menu Kết bạn:** Thanh chat nhanh trong quán hiển thị bong bóng thoại ngay trên đầu nhân vật (`Player` & `Peer`); chạm vào người chơi khác mở bảng thao tác (`Kết bạn` · `Mời chung bàn` · `Nhắn riêng` · `Mute người này`).
  4. **Quyền Mic Android (`RECORD_AUDIO`) & Mic Bàn học / Khoảng cách gần (Mặc định TẮT):** Khai báo `RECORD_AUDIO` + `MODIFY_AUDIO_SETTINGS`, xin quyền runtime đúng lúc người dùng bấm `Bật Mic Bàn học`, cấp `RESOURCE_AUDIO_CAPTURE` có kiểm soát cho origin nội bộ `cafe.mindclock.local`, định tuyến tín hiệu thoại phạm vi gần (`<= 220px` / cùng bàn học, tối đa 6 người) kèm nút Mute từng người.
- **Nguồn yêu cầu:** Kết quả phỏng vấn `/grill-me` (Q1 & Q2) ngày `04/12/2026`.
- **Phạm vi file dự kiến:**
  - Task & Docs: `tasks/T131-godot-lobby-world-channels-and-proximity-mic/*`, `docs/02-engineering/09-phong-hoc-realtime.md`
  - Backend FastAPI: `services/api/app/services/cafe_world_hub.py`, `services/api/app/routes/v1.py`, `services/api/tests/test_t131_cafe_world_channels_ws.py`
  - Android Kotlin & Flutter Bridge: `app/android/app/src/main/AndroidManifest.xml`, `app/android/app/src/main/kotlin/com/mindclock/app/{MainActivity.kt,GodotCafePlatformView.kt}`, `app/lib/ui/features/cafe/views/godot_cafe_fullscreen_host.dart`, `app/test/t131_lobby_channels_and_mic_bridge_test.dart`
  - Godot 4.3 Engine: `game_godot/scripts/{cafe_state.gd,peer_actor.gd,player_controller.gd,cafe_main_controller.gd}`, `game_godot/tests/test_cafe_headless.gd`
- **Source refs đã đọc:** `AGENTS.md §3–§5`, `.agents/plugins/godot-mcp/skills/godot-mcp/SKILL.md`, `godot-ui-control/SKILL.md`, `mindclock-android-native/SKILL.md`, `docs/01-product/08-phong-hoc-ai-va-ban-be.md`, `docs/02-engineering/09-phong-hoc-realtime.md`.
- **Điểm tiếp tục:** Đã hoàn tất `T131`, chuyển sang Chặng 3 (`T132`: NPC AI khung asset thật + Vietsub + Voice TTS).

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại.
- [x] Đã xác định mâu thuẫn/điểm chưa rõ và cập nhật hoặc ghi quyết định.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt hoặc ghi rõ phần chưa đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường; test không chạy có lý do.
- [x] Docs chuẩn/API/schema được cập nhật nếu hành vi thay đổi.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.
