# Plan T124

1. [x] Đóng gói 3 bộ Item Đồng hồ (`alarm_teal`, `pomodoro_rose`, `deep_gold` × 4 frame `96×96` PNG RGBA) từ `assets/cafe_v2/clocks/runtime/` sang `app/assets/cafe_v2/clocks/` và thêm vào `app/pubspec.yaml`.
2. [x] Web (`services/api/app/web/{index.html,portal.css,portal.js}`, `?v=t124`):
   - Thêm `#room-entry-dialog` (chào hỏi NPC, chọn môn/mục tiêu/thời lượng/mẫu đồng hồ, chat hỏi nhanh `/v1/cafe/npc/ask` trước khi vào phòng) và chặn cổng/dropdown vào thẳng `solo-study-room`/`group-study-room` để đi qua dialog setup.
   - Thêm Item Đồng hồ chạy động trên bàn học Canvas (vòng sáng + badge `mm:ss`) và thanh `#inroom-clock-widget` ngay trong phòng học (Start/Pause, Đổi Setup, Hỏi AI).
3. [x] Flutter (`app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`):
   - Điều hướng tất cả lần vào `solo-study-room`/`group-study-room` qua `_showStudyRoomSetupSheet` (chọn môn, thời lượng, mục tiêu, mẫu đồng hồ, chat hỏi nhanh `askNpc` trước khi vào).
   - Vẽ Item Đồng hồ pixel trên mặt bàn trong `_buildYSortedStageLayers` và hiển thị thanh `cafe-inroom-clock-bar` với bộ đếm giờ thực (`Timer.periodic`) ngay trong phòng học.
4. [x] Cập nhật test (`test_t109`, `t105` TC-05), chạy `node --check`, `pytest`, `flutter analyze`, `flutter test`, `check_docs_links.py`, `check_task_records.py`, cập nhật `docs/00-start/01-hien-trang.md`, commit & push `origin/main`.
