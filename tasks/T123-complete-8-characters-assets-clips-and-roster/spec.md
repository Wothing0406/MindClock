# Spec T123 — Hoàn thiện Đầy đủ 8 Nhân vật (`ms-vy-anh`, `chi-trang-hoa`, `anh-nam-sinh`, `bac-minh-su`, `co-ha-dia`, `coach-an-dgnl`, `khoi-chuyen-sinh`, `bao-thach-thuc`)

## Tiêu chí nghiệm thu (AC)
- **AC1 — Đủ 16 Frame Rõ nét (0 Placeholder/Empty Alpha) & Đồng bộ `assets/cafe_v2`:**
  - Cả 8 nhân vật có đủ 16 file PNG RGBA (`112x112`, `> 2KB`) trong `app/assets/cafe_v2/characters/<slug>/`: `idle-0..3`, `walk-0..3`, `sit-0..1`, `talk-0..1`, `cast-0..1`, `cheer-0..1`.
  - Chạy pipeline `.agents/skills/generate2dsprite/scripts/build_animation_clips.py` + `export_engine.py` sinh đầy đủ `frames_src`, `approved/master_rgba.png`, `animations` (`contact-sheet.png`, `clips/clip-*.webp`, `animation-clips.json`) và `engine_export` (`aseprite`, `godot`, `godot-sprite3d`, `engine-export.json`) vào `assets/cafe_v2/characters/<slug>/` và cập nhật `assets/cafe_v2/manifest.json` (19/19 nhân vật chuẩn đầy đủ).
- **AC2 — Chọn & Điều khiển Đủ 14 Nhân vật Trên Web + Flutter:**
  - Web `#hero-picker-strip` & `#select-hero` và Flutter `CafePlayableRoster.playableCharacters` cho phép chọn toàn bộ 14 nhân vật (gồm 6 nhân vật cũ + đủ 8 nhân vật mới: `ms-vy-anh`, `chi-trang-hoa`, `anh-nam-sinh`, `bac-minh-su`, `co-ha-dia`, `coach-an-dgnl`, `khoi-chuyen-sinh`, `bao-thach-thuc`), phát mượt `idle-0..3`, `walk-0..3`, `sit-0..1`, `talk-0..1`, `cast-0..1`, `cheer-0..1`.
- **AC3 — Xuất hiện & Roleplay Đủ Cả 8 Nhân vật Trong Bản đồ Web:**
  - Phân bố 8 nhân vật vào `MAPS` (`cafe-main`, `solo-study-room`, `group-study-room`, `boss-arena`) tại tọa độ sạch (0 đè collider/cổng/ghế), kích hoạt trạng thái `talk-0..1` khi đang mở hội thoại NPC (`state.activeNpc`) và gắn đủ nút hành động Roleplay + môn học cho tất cả 8 NPC.
- **AC4 — Kiểm thử & Gates:**
  - `test_t109_web_portal_and_auth_sync.py` kiểm tra toàn bộ 8 nhân vật x 16 pose (`128` URL `/cafe-assets/characters/...`) trả `200 OK > 2KB` và có mặt trong UI Web + `portal.js`.
  - `t105_lobby_roster_cafe_assets_and_combat_fx_test.dart` xác nhận từng thư mục của 8 nhân vật có đủ đúng 16 tên file `idle-0..3`, `walk-0..3`, `sit-0..1`, `talk-0..1`, `cast-0..1`, `cheer-0..1` (`> 2KB`) và `CafePlayableRoster.playableCharacters` đủ 14 nhân vật.
  - Pass `node --check`, `pytest`, `flutter analyze --no-pub`, `flutter test --no-pub`, `check_docs_links.py`, `check_task_records.py`, commit & push `origin/main`.
