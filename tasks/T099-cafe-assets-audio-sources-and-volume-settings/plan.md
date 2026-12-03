# Kế hoạch thực hiện T099

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Tạo hồ sơ `T099`; cắt xuất `gia-huy` 4x4 & 8 item mới (`items/runtime_extra`) | `gia-huy` export `pass`, 8 item `accepted: 8` | [x] |
| 2 | Viết `assets/cafe_v2/audio/AUDIO_CREDITS.md` và `docs/02-engineering/15-nguon-am-thanh-va-luat-mix-audio.md`, cập nhật `assets/cafe_v2/manifest.json` | Nguồn nhạc `CC0` rõ bản quyền, bus rõ | [x] |
| 3 | Mở rộng `CafeGraphicsSettings` (`guest_workspace.dart`) với `bgmVolume`, `sfxVolume`, `voiceVolume`, `audioMuted`, `effectiveGainFor()` | Unit test JSON + `gain^2` xanh | [x] |
| 4 | Nâng cấp `MeGuestScreen` (3 slider âm lượng + Mute + Preset) & `CafeHubScreen` / `MindClockShellScreen` (hiển thị âm lượng + Mute 1 chạm); cắt xuất `props/runtime_ortho`, `linh-ban-hoc`, `anh-khoa-it` | Responsive `320dp` 0 overflow; props 8/8 & nhân vật export pass | [x] |
| 5 | Viết `app/test/t099_cafe_audio_settings_test.dart`, chạy `flutter analyze`, `flutter test`, `check_docs_links.py`, `check_task_records.py`, commit & push | Toàn bộ cổng xanh | [x] |
