# Nhật ký thực hiện — T144

- **05/12/2026 — Phân tích phản hồi từ 2 ảnh chụp thực tế:**
  1. Ảnh 1 (`raid_lobby_modal` Godot): `open_raid_party_lobby("coop", 3)` tự nhét sẵn Gia Huy, Linh Bạn Học, Minh Khôi (`is_bot: true`) không gắn nhãn `[AI Đồng hành]`, đồng thời thẻ thành viên dòng 2468 còn dùng màu nâu cũ `Color(0.22, 0.16, 0.14)`.
  2. Ảnh 2 (`solo-study-room` Web `portal.js`/`index.html`): thừa đồng hồ góc trên phải (`#hud-timer-mini` + `#inroom-clock-widget` đè lên kệ sách dù đồng hồ bàn đã chạy); phòng Solo bị thả 4 NPC khác môn cùng lúc dù chọn 1 môn `Toán`; camera `1.22x` cắt chữ hai cổng biên (`nh Cafe`, `Sang Sân Bo`) và `MAP_PROPS` chèn thêm bàn cafe tròn đè lên bàn học chữ nhật đã có trong ảnh nền `solo-study-room.png`.
- **05/12/2026 — Triển khai & Kiểm chứng:**
  1. Cập nhật `cafe_state.gd`, `cafe_main_controller.gd`, `cafe_in_game_overlays.dart`: mở mặc định ở Solo 1 (`0` bot tự chèn); chuyển Co-op `2–4` người hiện slot trống `[CHỜ BẠN]` + nút chủ động `+ Ghép AI Đồng hành`; thẻ bot gắn nhãn rõ `[AI]`; dọn nốt màu thẻ nâu ở `raid_lobby_modal`.
  2. Gỡ prop bàn tròn/kệ/jukebox thừa đè lên nền `solo-study-room.png` ở Web, Godot (`0.02..0.41` left panel không che nhân vật/bàn) & Flutter; chỉ hiện duy nhất `1` NPC cố vấn theo môn đang chọn ở Phòng Solo; ẩn đồng hồ trùng trên góc phải Web và chỉnh mặc định camera `1.0x` + clamp nhãn cổng hai mép.
  3. Chạy kiểm chứng đầy đủ: `flutter analyze` (`0 issues`), `flutter test` (`19/19 passed`), `pytest` (`8/8 passed`), `python scripts/build_godot_cafe.py` (`GODOT_HEADLESS_TEST_PASS` + WebGL2 `43.34 MB`), OpenGL 3.3 visual capture (`t141_01..03.png`), rebuild container `api-api-1` và build APK release (`89,788,167` bytes, SHA256 `5244342C13F10D8C482589225302D926A60405EFC4980C3F179A96766A6B68B4`).
