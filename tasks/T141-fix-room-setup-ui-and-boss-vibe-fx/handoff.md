# Bàn giao — T141

- **Trạng thái:** `done`
- **Thay đổi đã làm:**
  - `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`: Sửa form `_showStudyRoomSetupSheet` với padding `20dp`, `maxLines` + `TextOverflow.ellipsis` chống cắt chữ trên `320dp`, bỏ trùng lặp `"Chọn Item Đồng hồ đặt trên bàn"`, giữ 3 trường gọn (`Chế độ & Môn` → `Thời lượng 25/45/60p` → `Mục tiêu`); nâng nút đáp án `_buildBossCombatDock` (`cafe-boss-opt-*`) lên `>= 48dp` cách `10dp` và thêm hào quang + chuyển động theo từng môn Boss.
  - `app/lib/ui/features/cafe/views/cafe_in_game_overlays.dart`: Đồng bộ toàn bộ `CafeRpgBattleAndTeamPvpDialog` sang bảng màu Cafe Gỗ Sồi Trầm – Vàng Đồng – Ngọc Bích (`#1D1510`, `#2E2219`, `#F4B95F`, `#166E64`, `#FDF6E9`), nâng `raid-answer-option-*`, `team-pvp-option-*` và các nút thao tác lên `>= 48dp` giãn cách `>= 10dp`, thêm hào quang + sprite động `cast`/`idle` riêng theo từng môn Boss.
  - `game_godot/scripts/live_boss_raid_stage.gd` & `game_godot/scripts/cafe_main_controller.gd`: Đồng bộ màu Cafe cho `focus_room_panel`, `boss_hud`, `raid_lobby_modal`, `quiz_modal`, `live_boss_top_hud`, `live_boss_dock`; tăng vùng bấm `>= 48px` (`separation = 10`, bỏ tràn ngang lưới 2×2); gắn `_subject_boss_avatar` (`AnimatedSprite2D`) + vòng hào quang nguyên tố đa quỹ đạo quay liên tục theo từng môn học.
  - `app/test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`, `app/test/t141_room_setup_and_boss_touch_targets_test.dart`, `game_godot/tests/test_cafe_headless.gd`: Cập nhật & bổ sung bộ test xác minh `T141`.
- **Kiểm chứng thực tế (`05/12/2026`):**
  - `flutter analyze --no-pub`: `No issues found!`.
  - `flutter test test/t141_room_setup_and_boss_touch_targets_test.dart test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart test/t138_rpg_battle_team_pvp_and_persona_test.dart`: **11/11 passed**.
  - `python scripts/build_godot_cafe.py`: `GODOT_HEADLESS_TEST_PASS` + `GODOT_WEB_EXPORT_READY total_mb=43.32` + 3 ảnh OpenGL 3.3 (`t141_01..03.png`) xác minh không tràn/cắt chữ và hào quang Boss sống động.
  - `flutter build apk --release --dart-define=MINDCLOCK_API_BASE_URL=https://api.ieltsoasis.site`: `dist/apk/mindclock-release.apk` (`89,564,583` bytes / `85.4 MB`, SHA256 `86EC428B4A24E09D68E826AF14B765722680D7A4175A99C4EBCC4690CE6906AA`).
- **Rủi ro / lưu ý còn lại:** Cần đồng bộ container web/API (`/download` mount `./dist/apk` trên VPS/Docker nếu người dùng muốn tải ngay bản APK `T141` qua HTTPS).
- **Git remote (`origin/main`):** Đã push commit `3bf0e66fd4a6961c451139f5e28ea07b50537afd` lên nhánh `main` (`https://github.com/Wothing0406/MindClock.git`).
- **Điểm tiếp tục chính xác:** Mở rộng/sử dụng trực tiếp trong bản APK `T141` (`dist/apk/mindclock-release.apk`); xem thêm kiểm chứng hình ảnh `t141_01..03.png`.
