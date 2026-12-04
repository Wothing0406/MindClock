# Bàn giao — T139

- **Trạng thái:** `done`
- **Nhánh & Commit đã push:** `main` (`835a3d2`)
- **Tóm tắt thay đổi chính:**
  1. Bổ sung sprite **Đại Boss Titan 16-Bit** (`app/assets/cafe_v2/bosses/titan-raid-boss.png` & `game_godot/assets/cafe_v2/bosses/titan-raid-boss.png`, `384×384` RGBA nearest-neighbor).
  2. Xây dựng [`live_boss_raid_stage.gd`](../../game_godot/scripts/live_boss_raid_stage.gd) và nâng cấp [`cafe_main_controller.gd`](../../game_godot/scripts/cafe_main_controller.gd): loại bỏ `quiz_modal` che kín màn hình khi đánh Boss, mở thoáng `70%` sân đấu 2D phía trên (Đại Boss + Tổ đội 1–4 người bao quanh + thanh HP/MP mini trên đầu + Vòng Đỏ AoE Đập Đất + Lướt Né Khiên Đỡ + Tia Sáng Liên Kích + Boss Phản Đòn) và đặt **Thanh Giải Đề QĐ 764** gọn ở `30%` đáy màn hình.
  3. Đồng bộ sân khấu trực quan `raid-live-arena-stage` và nút `Lướt Né / Khiên Đỡ Vòng Đỏ` lên Flutter [`cafe_in_game_overlays.dart`](../../app/lib/ui/features/cafe/views/cafe_in_game_overlays.dart) & [`t138_rpg_battle_team_pvp_and_persona_test.dart`](../../app/test/t138_rpg_battle_team_pvp_and_persona_test.dart).
- **Bằng chứng kiểm thử (`05/12/2026`, Windows 11):**
  - `python scripts/build_godot_cafe.py`: **`GODOT_HEADLESS_TEST_PASS`** + WebGL2 bundle `43.31 MB` + 4 ảnh OpenGL 3.3 `1280×720` (`t139_01..04.png`).
  - `flutter analyze --no-pub`: **`0 issues`**.
  - `flutter test --no-pub test/t138_rpg_battle_team_pvp_and_persona_test.dart`: **`2/2 PASS`**.
  - `pytest services/api/tests/test_t138_rpg_battle_team_pvp_and_persona.py`: **`3 passed`**.
  - `gradlew :app:testDebugUnitTest --no-daemon`: **`BUILD SUCCESSFUL`** + đóng gói `dist/apk/mindclock-release.apk` (`89,365,591` bytes / `85.2 MB`, SHA256 `95D3661AEA48ACBDD75B68245BDE55D552C79CBD4CC5D9103B828E99E6001983`).
- **Rủi ro & lưu ý trung thực:**
  - Bộ ảnh chụp thực chiến OpenGL 3.3 được render từ Godot 4.3 desktop; cần cài `dist/apk/mindclock-release.apk` lên điện thoại Android thật để kiểm tra thêm cảm giác chạm Joystick lướt né Vòng Đỏ AoE trên màn hình cảm ứng thực tế.
- **Điểm tiếp tục chính xác:** Cài `dist/apk/mindclock-release.apk` lên máy Android thật và `git pull` + restart dịch vụ `api` trên `api.ieltsoasis.site` để nghiệm thu Co-op Raid nhiều máy trực tuyến.
