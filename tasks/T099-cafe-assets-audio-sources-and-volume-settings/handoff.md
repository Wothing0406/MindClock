# Bàn giao nhiệm vụ T099

- **Trạng thái cuối:** `verifying` (đã xong code + kiểm thử Flutter/docs; chuẩn bị push `origin/main` + ghi SHA).
- **Đã làm:**
  - **Assets Quán Cafe v2 (`assets/cafe_v2/`, chưa commit nhị phân lớn lên git để nhẹ repo theo quy ước WIP asset):**
    - Sinh & cắt xuất hoàn chỉnh `host_image` 4x4 (16 frames RGBA 112x112, 5 clips `idle/walk/sit/talk_emote/cast`, `engine_export` Aseprite + Godot) cho **Gia Huy** (`characters/gia-huy`), **Linh Bạn Học** (`characters/linh-ban-hoc`) và **Anh Khoa IT** (`characters/anh-khoa-it`).
    - Sinh & cắt xuất `qa: pass` **8 vật phẩm mới** (`items/runtime_extra`: trà sữa nhóm, ly Bạc Xỉu, tờ đề 60%, vé gánh đồng đội, bánh việt quất, tai nghe Lo-fi, nến học tập, bút học bá) và **8 nội thất/props 2.5D mới** (`props/runtime_ortho`: máy pha espresso, kệ sách gỗ, bảng đen parabol, cửa sổ nắng, chậu monstera, bàn tròn học nhóm, jukebox neon, bảng trắng gắn sticky note). Cập nhật `assets/cafe_v2/manifest.json`.
  - **Âm thanh & Nguồn nhạc uy tín:** Tạo `assets/cafe_v2/audio/AUDIO_CREDITS.md` và `docs/02-engineering/15-nguon-am-thanh-va-luat-mix-audio.md` (Kenney.nl CC0 1.0, OpenGameArt CC0, Pixabay Content License + nhạc Procedural Original của MindClock, kèm thiết kế 4 bus & đường cong `slider^2` / `MusicDuck` -12 dB / -18 LUFS).
  - **Cài đặt âm lượng tách biệt trong Flutter (`app/`):** Mở rộng `CafeGraphicsSettings` (`bgmVolume`, `sfxVolume`, `voiceVolume`, `audioMuted`, `effectiveGainFor()`), gắn 3 thanh trượt + 3 preset + nút Mute tách khỏi báo thức tại `MeGuestScreen` và chip Mute/hiển thị nhanh trên `CafeHubScreen` + `MindClockShellScreen`.
- **Test đã chạy (03/12/2026, Windows):**
  - `flutter analyze --no-pub`: **0 issues**.
  - `flutter test --no-pub -j 1`: **219/219 passed** (bao gồm `test/t099_cafe_audio_settings_test.dart`).
  - `check_docs_links.py`: **PASS 841 Markdown files**; `check_task_records.py`: **Task records OK**.
- **Giới hạn / Chưa hoàn tất 100%:**
  - `Ông Hòa Hoài Cổ` và 9 giáo viên/NPC phụ còn lại vẫn dùng bộ rig SVG+PNG 29 frames x 9 clips (`rigs/runtime/`, `qa: pass`) vì `gemini-3.1-flash-image` vừa trả `HTTP 503 No capacity` khi tới lượt `Ông Hòa`; có thể gen tiếp tuần tự `host_image` khi server rảnh.
  - Chưa test phát live trên thiết bị Android vật lý.
- **Git:** `origin/main` đã có commit code+docs `d44d5af4936f18bd5f874225ff2b09934b072fcd` (`T099`); tiếp tục từ nhánh `main` nếu cần gen nốt `Ong Hoa Hoai Co` (`host_image` 4x4) hoặc nối live audio engine (`V2-04`).
