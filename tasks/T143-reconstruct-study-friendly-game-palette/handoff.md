# Bàn giao — T143

- **Trạng thái:** `done`
- **Thay đổi chính:**
  - Hợp nhất bảng màu Game Cafe Flutter (`app/lib/ui/features/cafe/cafe_palette.dart` + toàn bộ 5 file UI trong `app/lib/ui/features/cafe/views/`) và Godot 4.3 (`game_godot/scripts/cafe_main_controller.gd`) về hai lớp chuẩn MindClock: **Midnight Study Indigo** (`#101A30` / `#1C2944` + `#126F73` Study Teal + `#F4B95F` Sunrise Gold) cho khung HUD & sân chơi, và **Notebook Paper** (`#F7F7F2` / `#FFFFFF` + `#1B2741` Navy Ink + `#D7DFE5` Outline) cho form tạo phòng, thẻ câu hỏi & nút đáp án `>= 48dp`.
  - Bổ sung `clip_text` cho thanh header `live_boss_top_hud` trên Godot để nút `Rút lui` luôn hiển thị trọn vẹn; giữ nguyên toàn bộ `askedQuestionIds` prefetch (`T142`), `scopeBadgeVi`, và touch target `>= 48dp` (`T141`).
- **Kiểm thử (`05/12/2026` — Windows + NVIDIA OpenGL 3.3):**
  - `flutter analyze --no-pub`: `No issues found!`
  - `flutter test` (`t143_study_palette_consistency_test.dart`, `t142_boss_no_repeat_batch_and_scope_test.dart`, `t141_room_setup_and_boss_touch_targets_test.dart`, `t138_rpg_battle_team_pvp_and_persona_test.dart`, `t137_9boss_pacing_and_vision_grading_test.dart`, `t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`): **`18/18 passed`**
  - `python scripts/build_godot_cafe.py`: `GODOT_HEADLESS_TEST_PASS coins=40 practiced=8 room=MC-8899 zone=boss-arena hero=gia-huy` + WebGL2 **`43.33 MB`**
  - OpenGL 3.3 visual capture (`t141_01_solo_room_warm_cafe.png`, `t141_02_boss_arena_hoa_aura.png`, `t141_03_live_boss_combat_touch_dock.png`): Đã soi trực quan đạt chuẩn tương phản, không còn khung nâu đục hay nút chạm mép.
  - Release APK: `dist/apk/mindclock-release.apk` & `dist/apk/mindclock-android.apk` (`89,769,683` bytes / `85.6 MB`, SHA256 `298E07B094266B0C062F00CCEECD1BCC1F63FC80C13BB8206CA29596749F02B9`); `http://127.0.0.1:8000/download/mindclock-android.apk` -> `HTTP/1.1 200 OK` (`etag: "411156bbe2d0bf73e24648366a20e39b"`).
- **Rủi ro / Ghi chú:** Cloudflare CDN edge cache cũ có `Age: 2668` / `max-age=14400` trên URL không query string; dùng query cache-buster (`?v=t143`) hoặc sau khi TTL hết hạn sẽ phục vụ bản APK mới.
- **Điểm tiếp tục:** Đã đồng bộ & push nhánh `main` (`origin/main` SHA triển khai: `f646efc81bfd0a0f5456e2f39946242c7640c4c7`).
