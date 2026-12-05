# T146 — Stardew HUD Tối Giản, Tự Đóng Bảng Solo & NPC Kiểm Tra Nghỉ/Tạm Dừng, Sửa Tư Thế Ngồi, Floating Joystick & Đồng Bộ Chương Trình AI 1 Lần/Ngày

- **Trạng thái:** `done`
- **Mục tiêu:** Nâng cấp trải nghiệm không gian học 2D theo phong cách Stardew tối giản (`~88%` khung hình thoáng), tự đóng bảng thiết lập khi bắt đầu đếm giờ và kích hoạt NPC đến tận bàn kiểm tra khi nghỉ 5p/tạm dừng, sửa tư thế ngồi & layer đồng hồ/tên, chuyển Joystick sang dạng nổi đa vị trí theo vùng chạm, đồng bộ lộ trình tuần học bằng AI tối đa `1 lần/ngày` với độ khó ngẫu nhiên bỏ nhãn `Nhận biết / Thông hiểu / Vận dụng`, kèm chiến lược giữ chân người học và Content Matrix.
- **Nguồn yêu cầu:** User feedback + 4 ảnh chụp thực tế (`Solo Room panel`, `Top nav bar`, `Sitting pose at desk`, `Stardew Valley HUD reference`), ngày `05/12/2026`.
- **Chủ sở hữu/reviewer:** AI Coding Agent (`ponytail full`, `content-matrix`, `last30days`).
- **Phạm vi file dự kiến:**
  - `game_godot/scripts/cafe_main_controller.gd`
  - `game_godot/scripts/player_controller.gd`
  - `game_godot/scripts/npc_actor.gd`
  - `game_godot/scripts/cafe_state.gd`
  - `game_godot/tests/test_cafe_headless.gd`
  - `services/api/app/services/question_generator.py`
  - `services/api/app/services/morning_deck_service.py`
  - `services/api/app/services/gemini_service.py`
  - `services/api/app/routes/v1.py`
  - `services/api/tests/test_t146_daily_ai_sync_and_random_questions.py`
  - `services/api/tests/test_gemini_regen_and_grading.py`
  - `docs/00-start/01-hien-trang.md`
  - `content-matrix-2026-12-05.md`
- **Liên quan:** Nối tiếp `T145`, `T144`, `T143`, `T142`.
- **Source refs đã đọc:** `AGENTS.md §1–5`, `docs/01-product/08-phong-hoc-ai-va-ban-be.md`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/06-ai-va-cham-bai.md`, `docs/02-engineering/10-catalog-chuong-trinh-va-ke-hoach.md`.
- **Điểm tiếp tục:** Kiểm tra bản cài APK `dist/apk/mindclock-release.apk` trên máy Android thật nếu cần verify rung/joystick cảm ứng ngón tay thật.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại.
- [x] Đã xác định ranh giới an toàn `AGENTS.md §3`: phí xử lý khi không đạt ở lượt kiểm tra Nghỉ/Tạm dừng chỉ dùng **Xu Cafe trong game** (hoặc NPC nhắc nhở vui nhộn quanh bàn nếu 0 Xu/từ chối), tuyệt đối không trừ tiền thật hay trừ EXP/Chuỗi học tập.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt (`AC-01..AC-06`).
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường (`2026-12-05`).
- [x] Docs chuẩn/hiện trạng được cập nhật.
- [x] `handoff.md` nêu cách kiểm tra, bằng chứng build APK/Docker và điểm tiếp tục.
