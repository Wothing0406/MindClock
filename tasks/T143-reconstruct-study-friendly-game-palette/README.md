# T143 — Tái Cấu Tạo Toàn Bộ Hệ Màu Game Cafe Đồng Bộ Phong Cách MindClock & Dịu Mắt Cho Học Tập

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. Thống nhất toàn bộ bảng màu Game Cafe trên cả **Flutter** và **Godot 4.3** theo hệ token chuẩn MindClock (`MindClockTheme` — *"bình minh trên trang vở"* tại `docs/01-product/03-he-thiet-ke.md`): thay thế hoàn toàn các mảng màu nâu tối đục (`#1D1510`, `#231B16`, `#1C1613`, `#2B2018`, `#2E2219`, `#1F1A17`), tím tối (`#120F16`) và xám xanh rời rạc (`0.11, 0.14, 0.20`).
  2. Phân tách rõ 2 lớp màu khoa học cho học tập & tập trung:
     - **Lớp Khung / HUD / Sân Khấu 2D (`Midnight Study Indigo`):** `#101A30` (`backdropNight`), `#1C2944` (`hudSurface`), `#243456` (`hudSurfaceElevated`), chữ `#F7FAFF` (`hudText`), nhấn Study Teal `#126F73` / `#1FA6A0` và viền vàng bình minh dịu `#E8B86D` / `#F4B95F` — hài hòa tuyệt đối với các màn Báo thức & Focus khác của app.
     - **Lớp Đọc Đề & Form Thiết Lập Học Tập (`Notebook Paper`):** `#F7F7F2` (`studyPaper`) / `#FFFFFF` (`studyCard`) với chữ `#1B2741` (`studyInk`), chữ phụ `#526078` (`studyInkMuted`), badge phạm vi `#126F73` / `#1FA6A0`, viền thẻ `#D7DFE5` (`studyOutline`) cho form Tạo phòng, khung đọc câu hỏi & phương án A/B/C/D để học sinh đọc công thức/ngữ liệu lâu không mỏi mắt.
- **Source refs:** `app/lib/ui/features/cafe/cafe_palette.dart`, `app/lib/ui/features/cafe/views/{cafe_hub_screen.dart, cafe_landscape_game_screen.dart, cafe_in_game_overlays.dart, cafe_playable_canvas.dart, godot_cafe_fullscreen_host.dart}`, `game_godot/scripts/cafe_main_controller.gd`, `app/test/{t141_room_setup_and_boss_touch_targets_test.dart, t143_study_palette_consistency_test.dart}`.
- **Điểm tiếp tục:** Đã hoàn tất 5/5 bước, qua mọi kiểm thử Flutter/Godot/OpenGL 3.3, đóng gói APK release và bàn giao.
