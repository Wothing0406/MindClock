# Đặc tả nhiệm vụ — T131 (Chặng 2)

## Bối cảnh & Mục tiêu

Người dùng yêu cầu thế giới Game Cafe Godot phải vận hành như một quán học tập nhiều người thực thụ: mới vào game mở ngay **Sảnh Chờ (Lobby)** có **Popup Chọn Nhân vật** & **Chọn Kênh Quán** trước khi vào bàn học; nhiều người vào chung kênh hoặc nhảy sang kênh bạn bè; có bong bóng chat trên đầu, chạm người chơi để kết bạn, và bật Mic giao lưu ở bàn học (xin đúng quyền `RECORD_AUDIO` trên Android, mặc định tắt).

## Tiêu chí nghiệm thu (Acceptance Criteria)

- **AC-01 (Sảnh Chờ Lobby Chọn Nhân vật & Kênh Quán):** Khi khởi chạy thế giới Godot, `lobby_modal` hiển thị đầu tiên cho phép chọn 1 trong 14 nhân vật (có hình nhân vật + tên môn tiếng Việt chuẩn) và chọn Kênh Quán (`#01`, `#02`, hoặc Kênh Bạn Bè) rồi bấm `Vào Quán Học Bài`. Có nút `Sảnh / Kênh` trên HUD để đổi kênh hoặc đổi nhân vật bất cứ lúc nào.
- **AC-02 (World Channel Sharding 24 người/kênh & WebSocket 10Hz):** Backend cung cấp `GET /v1/cafe/channels`, `POST /v1/cafe/channels/join` (tự tạo kênh mới khi đầy `24` người) và `WS /v1/cafe/ws/{channel_id}` đồng bộ `move`, `chat`, `friend_invite`, `table_invite`, và `voice_signal` (chỉ định tuyến cho người trong bán kính gần `<= 220px` hoặc cùng bàn, tối đa `6` người).
- **AC-03 (Bong bóng Chat trên đầu & Menu Kết bạn):** Gửi chat hiện bong bóng thoại ngay trên đầu nhân vật (`Player` & `PeerActor`), tự ẩn sau `5.5s`, lọc độ dài `<= 120` ký tự; chạm vào người chơi khác mở bảng thao tác nhanh (`Kết bạn`, `Mời chung bàn`, `Nhắn riêng`, `Mute người này`).
- **AC-04 (Quyền Mic Android `RECORD_AUDIO` đúng lúc dùng, mặc định TẮT):** `AndroidManifest.xml` có `RECORD_AUDIO` và `MODIFY_AUDIO_SETTINGS`; Mic mặc định `false`; bấm nút Mic trong Godot gọi qua `MethodChannel('com.mindclock.app/mic_permission')` xin quyền runtime Android thật và chỉ cấp `PermissionRequest.RESOURCE_AUDIO_CAPTURE` cho `https://cafe.mindclock.local`.
