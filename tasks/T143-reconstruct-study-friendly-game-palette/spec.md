# Đặc tả — T143

## Acceptance Criteria
- **AC-01 (Một nguồn màu chuẩn MindClock Study-Cafe):**
  - Tạo token dùng chung `CafeStudyPalette` (`app/lib/ui/features/cafe/cafe_palette.dart`) ánh xạ trực tiếp từ `MindClockTheme` (`#101A30`, `#1C2944`, `#126F73`, `#F7F7F2`, `#FFFFFF`, `#1B2741`, `#526078`, `#F4B95F`, `#B23A48`, `#D7DFE5`) và bộ hằng `C_*` tương đương 1:1 trong `game_godot/scripts/cafe_main_controller.gd`.
- **AC-02 (Dọn sạch màu nâu đục / tím rời rạc lệch tông):**
  - Không còn màu `#1D1510`, `#120F16`, `#231B16`, `#1C1613`, `#2B2018`, `#2E2219`, `#1F1A17` trong các màn hình Game Cafe Flutter hay xám xanh rời rạc trong Godot.
- **AC-03 (Đọc đề & Form học tập dịu mắt, contrast cao):**
  - Form Tạo phòng học (`_showStudyRoomSetupSheet`) và khung Đọc câu hỏi / Đáp án A, B, C, D (`CafeRpgBattleAndTeamPvpDialog`, `_buildBossCombatDock`, `live_boss_dock`, `quiz_modal`) dùng nền giấy học tập ấm (`#F7F7F2` / `#FFFFFF` với chữ `#1B2741`, hoặc bản dịu mắt trên Godot `#101A30` + giấy đọc đề `#F4F6F9` / `#1C2944` hài hòa) đảm bảo độ tương phản cao, giữ nguyên vùng bấm `>= 48dp` & gap `>= 10dp`.
- **AC-04 (Kiểm chứng trực quan OpenGL 3.3, Flutter tests & Build APK mới):**
  - Toàn bộ Flutter tests (`t105`, `t137`, `t138`, `t141`, `t142`, `t143`), `flutter analyze`, Godot `build_godot_cafe.py`, ảnh chụp OpenGL 3.3 kiểm tra thực tế và `dist/apk/mindclock-release.apk` đạt chuẩn trước khi push `origin/main`.
