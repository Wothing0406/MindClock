# T124 — Bảng Setup & Hỏi Đáp Trước Khi Vào Phòng Học + Item Đồng Hồ Đếm Giờ Trong Phòng (Web & Flutter)

- **Trạng thái:** `done`
- **Mục tiêu:** Giải quyết triệt để tình trạng bước vào Phòng Solo / Phòng Nhóm bị nhảy thẳng vào phòng trống mà chưa thiết lập gì: (1) Bổ sung **Bảng Setup & Hỏi Đáp Bạn Học AI Trước Khi Vào Phòng (`#room-entry-dialog` trên Web & `_showStudyRoomSetupSheet` trên Flutter)** khi đi qua cổng, đổi map sang `solo-study-room`/`group-study-room` hoặc bấm vào phòng học; cho phép chọn môn học, mục tiêu phiên, thời lượng (`15/25/45/60p`), mẫu **Item Đồng hồ** (`alarm_teal`, `pomodoro_rose`, `deep_gold`) và chat hỏi trước Linh Bạn Học / Anh Khoa IT; (2) Đóng gói **3 bộ Item Đồng hồ pixel động** vào `app/assets/cafe_v2/clocks/` + `app/pubspec.yaml` và đặt trực tiếp **Item Đồng hồ Đếm Ngược thật trên mặt bàn học trong phòng** kèm thanh điều khiển đồng hồ & chat nhanh ngay trong phòng học trên cả Web (`#inroom-clock-widget`) lẫn Flutter (`cafe-inroom-clock-bar`).
- **Nguồn yêu cầu:** User (`2026-12-04`): `"khi vào phòng học hay gì chưa có bảng chọn hay nói để hay chat gì hỏi người dùng và setup trước rồi mới vào chứ không không vào thẳng vậy và chưa có đồng hồ item đồng hồ đếm giờ ngay trong phòng học,.."`.
- **Chủ sở hữu/reviewer:** AI + QuangDev.
- **Phạm vi file dự kiến:**
  - `tasks/T124-study-room-entry-setup-chat-and-clock-item/*`
  - `app/assets/cafe_v2/clocks/{alarm_teal,pomodoro_rose,deep_gold}/*.png` + `app/pubspec.yaml`
  - `services/api/app/web/{index.html,portal.css,portal.js}` (`?v=t124`)
  - `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`
  - `services/api/tests/test_t109_web_portal_and_auth_sync.py`
  - `app/test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`
  - `docs/00-start/01-hien-trang.md`
- **Liên quan:** Kế thừa `T116`, `T122`, `T123`.
- **Source refs đã đọc:** `assets/cafe_v2/clocks/runtime/`, `services/api/app/web/{index.html,portal.css,portal.js}`, `services/api/app/web_portal.py`, `app/lib/ui/features/cafe/views/{cafe_playable_canvas.dart,cafe_hub_screen.dart}`.
- **Điểm tiếp tục:** Tạo bộ đồng hồ pixel `4x/6x` vào `app/assets/cafe_v2/clocks/` rồi cài đặt bảng Setup/Chat trước khi vào phòng và Item Đồng hồ đếm giờ trong phòng trên Web & Flutter.

## Cổng trước coding

- [x] Đã kiểm tra `assets/cafe_v2/clocks/runtime/{alarm_teal,pomodoro_rose,deep_gold}` và cơ chế route `/cafe-assets/` trong `web_portal.py`.
- [x] Đã rà soát các test Flutter hiện hành (`t097`, `t101`, `t105`, `study_focus_local_test.dart`) để bảo đảm tương thích ngược.
- [x] `spec.md`, `plan.md`, `tests.md` có AC/TC cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có kết quả thực tế.
- [x] Docs chuẩn được cập nhật.
- [x] `handoff.md` có SHA commit và điểm tiếp tục.
