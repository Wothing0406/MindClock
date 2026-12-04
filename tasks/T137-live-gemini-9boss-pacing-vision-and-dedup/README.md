# T137 — Kích Hoạt Live Gemini 3 Flash + AI Vision Chấm Viết Tay, Mở Khóa Đầy Đủ 9+ Boss Đa Môn THPT, Tỷ Lệ 60/40 Tiến Độ Thực Năm Học 2026–2027, Thang Độ Khó Anti-Triviality Theo Level & Chống Trùng Lặp 100% Bằng Hash/Embedding

- **Trạng thái:** `done`
- **Mục tiêu:** Tái cấu trúc toàn diện pipeline sinh đề trực tuyến bằng Gemini API thời gian thực, mở khóa đầy đủ hệ thống Boss cho tất cả các môn THPT (`Toán`, `Vật lí`, `Hóa học`, `Sinh học`, `Ngữ văn`, `Lịch sử`, `Địa lí`, `Tin học`, `Tiếng Anh`, `GDKT&PL`), đồng bộ tuần học thực tế năm học `2026–2027` theo tỷ lệ `60% hiện tại + 40% ôn tập/hay sai`, tích hợp chấm ảnh bài giải viết tay bằng AI Vision cho Phần III QĐ 764, leo thang độ khó theo `playerLevel`/`bossLevel` và chống trùng lặp `100%` qua `user_question_history`.
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày `05/12/2026`.
- **Chủ sở hữu/reviewer:** Backend AI + EdTech Curriculum + Flutter/Godot Client.
- **Phạm vi file dự kiến:**
  - `firestore.rules`, `firestore.indexes.json`
  - `services/api/app/config.py`, `services/api/.env.example`, `services/api/app/services/gemini_service.py`
  - `services/api/app/services/subject_memory_service.py`, `scripts/sync_curriculum_and_blueprint.py`
  - `services/api/app/services/question_generator.py`, `services/question_generator.py`
  - `services/api/app/services/boss_arena_service.py`, `services/api/app/routes/v1.py`, `services/api/app/schemas.py`
  - `app/lib/domain/models/subject_catalog.dart`, `app/lib/domain/services/morning_question_selector.dart`
  - `app/lib/domain/cafe/cafe_playable_roster.dart`, `app/lib/ui/features/cafe/views/cafe_in_game_overlays.dart`, `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`
  - `app/lib/ui/features/guest_shell/views/diagnostic_practice_sheet.dart`
  - `game_godot/scripts/cafe_state.gd`, `game_godot/scripts/cafe_main_controller.gd`, `game_godot/tests/test_cafe_headless.gd`
  - `services/api/app/web/portal.js`
- **Liên quan:** Kế thừa `T135`, `T136`.
- **Source refs đã đọc:** `AGENTS.md §2–5`, `docs/01-product/04-tai-khoan-quyen-rieng-tu.md` (không lưu ảnh bài làm mặc định), `docs/02-engineering/05-ngan-hang-cau-hoi.md`, `docs/02-engineering/06-ai-va-cham-bai.md`.
- **Phát hiện Root-Cause trước khi sửa:**
  1. `GEMINI_PRIMARY_MODEL=gemini-3.5-flash` trên `generativelanguage.googleapis.com` bị treo `ReadTimeout (>8.4s)` khiến backend rơi về bộ mẫu tĩnh; trong khi `gemini-3-flash-preview` (`1.43s`) và `gemini-3.5-flash-lite` (`1.02s`) trả `HTTP 200` tức thì. Đồng thời `generate_exam_or_practice_set` đang để mặc định `prefer_live_gemini=False`.
  2. `SubjectCatalog` (`subject_catalog.dart`) để `hasApprovedQuestions: false` cho 8 môn (`Ngữ văn`, `Vật lí`, `Hóa học`, `Lịch sử`, `Địa lí`, `Tin học`, `Công nghệ`, `GDKT&PL`); `cafe_in_game_overlays.dart` & `portal.js` gán trùng `boss-ngu-phap` (Boss Tiếng Anh) cho hàng loạt môn khác; `game_godot` ở `T133` gộp `boss-arena` vào `group-study-room` và chỉ hiển thị 4 nút môn.
  3. `ensure_memories_for_user` (`subject_memory_service.py`) không tự cập nhật `current_week`/`current_chapter` khi ngày thực tế sang tháng 12, và `morning_question_selector.dart:224` gán cứng `'Tính đơn điệu của hàm số'`.
- **Điểm tiếp tục:** Bước 1 trong `plan.md`.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và xác minh root-cause bằng benchmark trực tiếp trên live Gemini API.
- [x] Đã chốt quy tắc bảo mật ảnh bài làm (chỉ chấm trên RAM qua Gemini Vision, không lưu ảnh mặc định theo `AGENTS.md §3`).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường.
- [x] Docs chuẩn/API/schema được cập nhật.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.
