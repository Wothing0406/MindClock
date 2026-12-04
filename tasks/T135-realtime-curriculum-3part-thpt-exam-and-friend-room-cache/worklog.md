# Nhật ký làm việc — T135

## 05/12/2026 — Hoàn thành `T135`: Đề Chuẩn THPT 3 Phần, Lộ Trình Tháng 12 (`Vectơ Không Gian Oxyz`), Mã Phòng Bạn Bè & Xóa Cache Phòng

- **Bước 1 (Backend FastAPI):**
  - Cập nhật `morning_deck_service.py`: thêm `get_realtime_curriculum_focus(grade_band, month)` (Tháng 11–12 Lớp 12 ưu tiên `Vectơ trong không gian, Hệ trục tọa độ Oxyz & Mẫu số liệu ghép nhóm`; Lớp 11 `Giới hạn - Hàm số liên tục & Quan hệ song song`; Lớp 10 `Hệ thức lượng & Vectơ`), xóa sạch câu cơ bản `y=(2x-1)/(x+3)`, ép `band >= 3` khi `force_review_old_topic=True`, và bổ sung đầy đủ Solver 3 Phần (`exam_part = 1` `mcq`, `exam_part = 2` `true_false_4` 4 mệnh đề `a,b,c,d`, `exam_part = 3` `short_answer`).
  - Cập nhật `cafe_world_hub.py`, `schemas.py`, `routes/v1.py`: hỗ trợ chuẩn hóa mã phòng bạn bè (`MC-8899` -> `room_MC8899`), lưu & trả `hostZone` trong `channel_welcome`, dọn ghost peers theo TTL và thêm endpoint `POST /v1/cafe/rooms/{channel_id}/clear-cache`.
- **Bước 2 (Flutter Client):**
  - Nâng cấp `diagnostic_question_bank.dart`, `solo_training_question_bank.dart`, `diagnostic_practice_sheet.dart`, `today_screen.dart`: gỡ câu tiệm cận 1 bước, thêm `DiagnosticStatement`, `evaluateTrueFalse4` (thang điểm Bộ GD&ĐT `0,1 / 0,25 / 0,5 / 1,0đ`), `evaluateShortAnswer` (chấp nhận `,` và `.`, chẩn đoán bẫy số học) và băng tiêu đề `PHẦN I` · `PHẦN II` · `PHẦN III` rõ chữ.
- **Bước 3 & 4 (Godot 4.3 Cafe + Android WebView + Kiểm chứng):**
  - Nâng cấp `cafe_state.gd`, `cafe_main_controller.gd`, `godot_cafe_fullscreen_host.dart`, `GodotCafePlatformView.kt`: giao diện Đề 3 Phần rõ chữ trong game, nút `Mời Bạn & Cache` mở `room_cache_modal` (`#MC-XXXX` + tự đồng bộ `hostZone` + `Xóa Cache Phòng & Làm Mới Kết Nối` gọi `webView.clearCache(true)`).
  - Xuất WebGL2 (`43.12 MB`), kết xuất & kiểm tra 4 ảnh OpenGL 3.3 (`t135_01..04.png`), vượt qua `pytest` (`15 passed`), `flutter analyze` (`0 issues`) và `flutter test` (`11 passed`).
