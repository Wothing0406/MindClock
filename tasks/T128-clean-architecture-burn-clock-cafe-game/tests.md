# Tests & Verification Mapping (T128)

| AC | TC | Phạm vi kiểm tra | Trạng thái |
|---|---|---|---|
| AC1 | TC1 | Đã xóa hẳn 7 file UI cũ (`StudySpaceScreen`, `ArenaScreen`, `ArenaStageWidget`, `ArenaLobbyPanel`, `ArenaPvpLobby`, `ArenaSpriteStage`, `ArenaSkillHand` — ~7.820 dòng) và 14 chip chữ NPC + 4 nút chữ D-pad dưới map; giữ nguyên 100% file asset `cafe_v2` | **PASS** (`git status` xác nhận 0 asset bị xóa; `flutter analyze --no-pub` 0 issues) |
| AC2 | TC2 | 3 tab `Báo thức` · `Game Cafe` · `Hồ sơ`; đặt giờ đốt đồng hồ trong `Game Cafe` chạy thật trên `StudyFocusViewModel`, giữ giờ khi đổi tab, nhận Xu thật vào `GuestWorkspaceViewModel` khi chạm `00:00`, gọi nước Barista trừ Xu thật & mở `Sân Boss` trong thế giới 2D | **PASS** (`app/test/t128_burn_clock_cafe_game_loop_test.dart` + 15 bộ regression gồm `320dp` phóng chữ `200%` xanh 100%) |
| AC3 | TC3 | Kết xuất & tự soi trực quan 8 ảnh PNG thật (`390×844` dọc & `844×390` ngang `16:9`) + đóng gói `app-release.apk` (`dist/apk/mindclock-release.apk`) | **PASS** (`t128_01..08.png` kiểm tra 2 vòng sạch lỗi cắt chữ/chồng nhãn; `dist/apk/mindclock-release.apk` `69,629,847` bytes / `66.4MB`, SHA256 `2199C93774FFE0D7EF6CCE44A52C418B1CBA9BD0B67927D9C0D98A14D9F65F95`) |
