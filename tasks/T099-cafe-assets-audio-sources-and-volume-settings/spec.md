# Đặc tả nhiệm vụ T099 — Assets Quán Cafe & Cài đặt âm lượng tách bus

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Asset nhân vật & item còn thiếu trong `assets/cafe_v2/` | Có đủ `gia-huy` sprite sheet + 5 clips + export (`frames: 16, warnings: 0`), `items/runtime_extra` (8 items QA pass), và bộ prop/NPC bổ sung cập nhật vào `manifest.json` | Kiểm tra script + `contact-sheet.png` |
| AC-02 | Nguồn âm thanh BGM/SFX & luật mix | Có tài liệu chuẩn `AUDIO_CREDITS.md` + `docs/02-engineering/15-nguon-am-thanh-va-luat-mix-audio.md` liệt kê nguồn `CC0` / creator-safe & thông số bus (`BGM`, `SFX`, `Voice`, ducking, `gain = slider^2`) | Check doc links |
| AC-03 | Lưu bền vững & chuẩn hóa `CafeGraphicsSettings` | Lưu được `bgmVolume`, `sfxVolume`, `voiceVolume` (`0.0..1.0`) + `audioMuted`, tương thích ngược JSON cũ, có `effectiveGainFor(bus)` dùng `gain^2` & `0.0` khi mute | TC-01 (Dart unit) |
| AC-04 | Chỉnh âm lượng rõ trên `MeGuestScreen` & tắt nhanh ở `CafeHubScreen` | Tab `Tôi` hiển thị 3 thanh trượt + preset + công tắc Mute (`me-audio-mute-toggle`); tab `Quán Cafe` có nút tắt/bật nhanh (`cafe-quick-mute-toggle`) mà không ảnh hưởng báo thức Android, không tràn ở `320dp` | TC-02, TC-03 (Flutter widget) |
