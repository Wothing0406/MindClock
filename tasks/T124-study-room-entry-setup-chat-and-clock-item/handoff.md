# Handoff T124

- **Trạng thái:** `done`
- **Tóm tắt thay đổi:**
  - `app/assets/cafe_v2/clocks/{alarm_teal,pomodoro_rose,deep_gold}/{tick-12,tick-3,ring-l,ring-r}.png` + `app/pubspec.yaml`: đóng gói 3 mẫu Item Đồng hồ đếm giờ pixel (`96×96` PNG RGBA).
  - Web [`services/api/app/web/index.html`](../../services/api/app/web/index.html), [`portal.css`](../../services/api/app/web/portal.css), [`portal.js`](../../services/api/app/web/portal.js) (`?v=t124`): thêm `#room-entry-dialog` hỏi đáp & setup trước khi vào `solo-study-room`/`group-study-room` (chào bởi Linh Bạn Học / Anh Khoa IT, chat nhanh `/v1/cafe/npc/ask`, chọn môn/mục tiêu/thời lượng/mẫu đồng hồ, mic/cam mặc định tắt) + Desk Clock sprite ngay trên bàn Canvas + `#inroom-clock-widget` trong phòng học.
  - Flutter [`app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`](../../app/lib/ui/features/cafe/views/cafe_playable_canvas.dart): điều hướng cổng/tab vào phòng học qua `_showStudyRoomSetupSheet` (hỏi đáp AI + setup môn, mục tiêu, thời lượng, mẫu đồng hồ), đặt Item Đồng hồ pixel ngay trên bàn trong `_buildYSortedStageLayers` và hiển thị `cafe-inroom-clock-bar` chạy đồng hồ `Timer.periodic` trong phòng.
  - Tests [`services/api/tests/test_t109_web_portal_and_auth_sync.py`](../../services/api/tests/test_t109_web_portal_and_auth_sync.py) và [`app/test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`](../../app/test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart) (`TC-05`).
- **Cách kiểm tra & Kết quả (`2026-12-04`):** `node --check` PASS · `pytest -q` `13 passed` · `flutter analyze --no-pub` `0 issues` · `flutter test --no-pub` (13 suite Cafe & Arena) `+51 passed`.
- **Git & Remote:** Commit `bb476fb` (`main` -> `origin/main` verified `bb476fb7de3b4c7e67439bcb63013b3c722ff303`).
- **Điểm tiếp tục chính xác:** Đã hoàn tất T124 và kiểm thử đầy đủ. Khi bật Docker Desktop trên máy host, chạy `Push-Location services/api; docker compose up -d --build api` để xuất bản web `?v=t124` lên container live.
