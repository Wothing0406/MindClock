# Spec T124 — Bảng Setup + Chat Trước Khi Vào Phòng Học & Item Đồng Hồ Trong Phòng

## Tiêu chí nghiệm thu (AC)
- **AC1 — Bộ Asset Item Đồng hồ Đếm giờ Thực thụ (`app/assets/cafe_v2/clocks/`):**
  - Xuất 3 bộ đồng hồ pixel rõ nét (`alarm_teal`, `pomodoro_rose`, `deep_gold` × 4 frame `tick-12`, `tick-3`, `ring-l`, `ring-r`, scale `6x` `96×96` PNG RGBA) vào `app/assets/cafe_v2/clocks/` và khai báo `- assets/cafe_v2/clocks/` trong `app/pubspec.yaml` để phục vụ trực tiếp trên Flutter & Web (`/cafe-assets/clocks/...`).
- **AC2 — Bảng Hỏi Đáp + Setup Bắt buộc Trước Khi Vào Phòng Học (Web & Flutter):**
  - Khi người dùng đi vào cổng `Phòng Solo` / `Phòng Nhóm` hoặc đổi sang phòng học từ bộ chọn bản đồ/chip, hệ thống **không nhảy thẳng vào phòng** mà mở bảng thiết lập trước khi vào (`#room-entry-dialog` trên Web; `_showStudyRoomSetupSheet` trên Flutter):
    - Nhân vật đồng hành (`Linh Bạn Học` hoặc `Anh Khoa IT`) chào và hỏi mục tiêu buổi học ngay đầu bảng.
    - Cho phép chọn Môn học (`TOAN`..`GDCD`), Mục tiêu phiên học, Thời lượng (`15/25/45/60` phút), Mẫu **Item Đồng hồ** (`alarm_teal`, `pomodoro_rose`, `deep_gold`) và khung **Chat hỏi nhanh trước khi vào phòng** (gọi `/v1/cafe/npc/ask` / `npcGateway.ask` hoặc fallback theo môn).
    - Nút xác nhận **Vào phòng & Chạy đồng hồ** hoặc **Vào phòng chuẩn bị**; bấm Hủy quay lại vị trí hiện tại an toàn.
    - Trạng thái Mic/Cam giữ mặc định tắt theo `AGENTS.md §3`.
- **AC3 — Item Đồng hồ Đếm giờ & Thanh Điều khiển Ngay Trong Phòng Học:**
  - Khi ở trong `solo-study-room` hoặc `group-study-room`, cả **Web Canvas** và **Flutter `CafePlayableStageCard`** hiển thị **Item Đồng hồ pixel đang chạy ngay trên mặt bàn học** (tự lật frame `tick-12`/`tick-3` khi chạy, `ring-l`/`ring-r` khi sắp hết giờ) kèm nhãn `mm:ss`.
  - Hiển thị **In-Room Study Clock HUD (`#inroom-clock-widget` trên Web, `cafe-inroom-clock-bar` trên Flutter)** với thời gian đếm ngược, môn học + mục tiêu, nút Bắt đầu/Tạm dừng, Đổi Setup & Hỏi Bạn học AI ngay trong phòng.
- **AC4 — Kiểm chứng & Đồng bộ Repo:**
  - Cập nhật `test_t109_web_portal_and_auth_sync.py` (kiểm 12 frame đồng hồ HTTP `200 OK`, `#room-entry-dialog`, `#inroom-clock-widget`, `?v=t124`) và `t105_lobby_roster_cafe_assets_and_combat_fx_test.dart` (kiểm 3 bộ đồng hồ × 4 frame).
  - Pass `node --check`, `pytest`, `flutter analyze --no-pub`, `flutter test --no-pub`, `check_docs_links.py`, `check_task_records.py`, commit & push `origin/main`.
