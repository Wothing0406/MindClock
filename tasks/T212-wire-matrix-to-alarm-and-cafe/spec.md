# Spec — T212: Nối Ma trận đề cương vào Báo thức sáng & Quán Cafe

## Nguồn yêu cầu
Người dùng hỏi: *"và cái ôn tập theo ma trận và đề cương này sẽ được áp dụng vào cái báo thức học tập quán cafe luôn chứ ? tại sao chỉ aplly được mỗi cho phần luyện đề thôi"*.

## Phân tích & Mở rộng
1. **Luồng dữ liệu thật:**
   - **Báo thức sáng (`ios_web_api`):** `GET /api/v1/challenges/wake` → `ChallengeService.get_wake_challenge(user)` → `ChallengeRepository.find_active_matrix_context(user.id, subjects)` đọc `exam_matrices` (`status='active'`, `scope='personal'` hoặc `'group'` mà user đang tham gia) + `exam_matrix_cells` (`user_confirmed=True`, sắp theo `armor_remaining DESC, weight_points DESC`) → `load_challenge_deck(..., matrix_topic_ids=...)` ưu tiên câu hỏi khớp chủ đề → trả thêm trường tùy chọn `activeMatrix`.
   - **Quán Cafe (`apps/ios-pwa` → `game_godot`):** `CafeGameScreen.tsx` gọi `GET /v1/matrices/vault?scope=personal` (fallback `group`) đẩy `activeMatrixId/Title/Subject/Topics` vào `hostPayload`. `cafe_state.gd` cũng có `fetch_online_active_matrix()` cho bản chạy trực tiếp. Khi gọi `/v1/exams/generate` (hoặc `generate-practice`), `cafe_main_controller.gd` truyền `matrixId` + `topicId` (đã được `ExamGenerateRequest` và `question_generator.py` hỗ trợ sẵn). Bộ sinh `TOAN` offline trong `cafe_state.gd` cũng ưu tiên `active_matrix_topics`.
2. **4 trạng thái UI:**
   - (a) Đang tải: không chặn màn báo thức/game nếu vault chậm; dùng câu bình thường ngay khi cần.
   - (b) Chưa có ma trận active: không hiện nhãn ma trận, hoạt động như cũ theo TKB/môn chọn.
   - (c) Lỗi / mất mạng: bắt lỗi im lặng ở client, fallback deck offline (`offlineDeck` / bộ sinh Godot cục bộ) — báo thức không bao giờ hỏng.
   - (d) Tên ma trận dài / đổi môn: cắt gọn tối đa 28–36 ký tự khi hiển thị; chỉ gắn nhãn & ưu tiên ma trận khi khớp đúng môn đang học/đánh Boss.
3. **Điểm mù / Rủi ro:**
   - Bảng `exam_matrices` / `exam_matrix_cells` chỉ được quản lý bởi migration Alembic của `services/api`; ORM trong `services/ios_web_api/app/db.py` chỉ mirror read-only đúng schema 1:1.
   - Câu hỏi của user không có `matrix_id` trong DB cũ hoặc topic slug hơi lệch: xử lý bằng khớp chuỗi linh hoạt (`topic_id` exact hoặc chứa nhau) và fallback tự nhiên.
   - `activeMatrix` trên `get_wake_challenge` là trường tùy chọn để không phá vỡ client cũ / test `T169`.

## Acceptance Criteria
- **AC-1:** `ChallengeRepository.find_active_matrix_context` tìm được ma trận `active` cá nhân hoặc nhóm (active membership) đúng môn, bỏ qua draft/archived/nhóm người lạ; ưu tiên ô còn `armor_remaining > 0`.
- **AC-2:** `GET /api/v1/challenges/wake` trả câu hỏi ưu tiên chủ đề trong ma trận và đính kèm `activeMatrix`; không có ma trận hoặc không có câu khớp thì fallback mượt không lỗi.
- **AC-3:** `WakeChallengeScreen.tsx` hiển thị nhãn ngắn `"Theo ma trận: ..."` khi có `activeMatrix`.
- **AC-4:** `CafeGameScreen.tsx` tải và chuyển tiếp `activeMatrix*` qua `hostPayload` (im lặng khi guest/lỗi mạng).
- **AC-5:** `game_godot/scripts/cafe_state.gd` & `cafe_main_controller.gd` lưu/lọc `active_matrix_*`, gửi `matrixId` + `topicId` lên `/v1/exams/generate*`, ưu tiên topic cho bộ đề `TOAN` offline và hiện nhãn ma trận gọn ở thanh môn Solo / tiêu đề câu hỏi.
- **AC-6:** Pass test pytest `ios_web_api`, Godot headless, Web PWA `tsc -b` + `vitest` + `vite build`, `check_task_records.py`, deploy `ios-web-api` + `ios-pwa` + Godot Web bundle lên VPS và xác minh `HTTP 200`.
