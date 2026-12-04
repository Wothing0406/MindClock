# Handoff T128

- **Trạng thái:** `done`
- **Git / Nhánh đã đồng bộ:** `origin/main` — commit `9874fe1` (`T128`).
- **Tóm tắt thay đổi:**
  - Xóa triệt để 7 file UI cũ trùng lặp (`study_space_screen.dart`, `arena_screen.dart`, `arena_stage_widget.dart`, `arena_lobby_panel.dart`, `arena_pvp_lobby.dart`, `arena_sprite_stage.dart`, `arena_skill_hand.dart` — tổng ~7.820 dòng) và xóa dải 14 chip chữ NPC + 4 nút chữ D-pad + đồng hồ giả `int _roomSecondsLeft` dưới bản đồ, giữ nguyên 100% file asset trong repo.
  - Tổ chức lại 3 tab rõ chức năng: `Báo thức` (đồng hồ thực & danh sách báo thức ngay đầu màn) · `Game Cafe` (lõi `StudyFocusViewModel` đốt giờ thật thưởng Xu thật -> gọi nước Quầy Minh Barista / đấu Sân Boss ngay trong thế giới 2D dọc & ngang `16:9`) · `Hồ sơ` (tách riêng màn `Menu & Cài đặt`).
  - Sửa lỗi mất nút nhận thưởng khi đồng hồ chạm `00:00`, sửa vùng hit-test nút máy ảnh trên `MeGuestScreen`, thay toàn bộ emoji còn sót bằng icon vector và tinh chỉnh bố cục trực quan qua 2 vòng soi 8 ảnh render thực tế (`390×844` & `844×390`).
- **Kiểm thử & môi trường (`04/12/2026`, Windows 10, Flutter 3.50.0 / Dart 3.14.0):**
  - `flutter analyze --no-pub`: **0 issues**.
  - `flutter test --no-pub` (`t128_burn_clock_cafe_game_loop_test.dart` cùng 15 bộ kiểm thử Cafe / StudyFocus / Backend Contract / Community / Avatar-Audio ở `320dp` phóng chữ `200%`): **100% PASS**.
  - Ảnh kiểm chứng thực tế: 8 ảnh PNG độ phân giải cao (`t128_01..08.png`) đính kèm trong `t128_visual_verification.md`.
  - Bản APK phát hành: `dist/apk/mindclock-release.apk` (`69,629,847` bytes / `66.4MB`, SHA256 `2199C93774FFE0D7EF6CCE44A52C418B1CBA9BD0B67927D9C0D98A14D9F65F95`).
- **Rủi ro / chưa kiểm trên phần cứng vật lý:**
  - Chưa cài chạy trực tiếp trên điện thoại Android thật (Xiaomi/Samsung/Oppo) để đo âm lượng chuông màn khóa OEM thực tế và tốc độ khung hình GPU trên thiết bị tầm thấp; Docker Desktop trên máy host hiện đang tắt nên tunnel `https://api.ieltsoasis.site` chờ bật container backend khi cần đồng bộ online.
- **Điểm tiếp tục chính xác:**
  - Cài `dist/apk/mindclock-release.apk` lên máy Android thật kiểm thử chuông màn khóa + đăng nhập Google Credential Manager + vòng lặp ngồi bàn đốt giờ trong `Game Cafe`.
