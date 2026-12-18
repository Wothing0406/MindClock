# Đặc tả T183 — AI System Prompts Fullstack & Quota Backup/Resume

## Phân tích & Mở rộng
1. **Luồng dữ liệu thật:**
   - **System Prompt Registry (`ai_system_prompts.py`):** Gom toàn bộ system prompt theo vai trò (`tutor_socratic`, `exam_generator`, `vision_grader`, `cafe_npc`, `study_planner_ocr`), đồng bộ 12 môn GDPT 2018 (tách `CONG_NGHE_CN` & `CONG_NGHE_NN`), giữ biên an toàn anti-injection (`<student_input>`, `<server_rubric>`, `<seed_bank_question>`), cấm lộ đáp án sớm và cấm rò rỉ chữ kỹ thuật ra UI.
   - **Quota Guard & Auto-Backup (`ai_quota_backup_service.py` + `models.py` + `0019_ai_quota_and_backups.py`):**
     - Đếm lượt dùng AI theo ngày/phút qua Redis/DB (`AiQuotaCounter`) và cập nhật ngay khi upstream Gemini trả `429` / `RESOURCE_EXHAUSTED` (đọc `Retry-After` để khóa mềm đến `resetAt`).
     - 3 trạng thái: `ok` (`< 80%`), `near_limit` (`80%..99%`), `exhausted` (`>= 100%` hoặc upstream `429`).
     - Khi gần hết hoặc hết lượt: tự động sao lưu yêu cầu/bản nháp bài đang làm vào `ai_work_backups` (`saved` / `pending_resume`) và `localStorage`, đồng thời trả thông tin hẹn giờ hồi (`resetAtIso`, `retryAfterSeconds`).
     - Khi hồi lượt (`POST /v1/ai/backups/{id}/resume` khi `status != 'exhausted'`): backend tự chạy tiếp tác vụ dở dang (`tutor_ask`, `exam_generate`, `cafe_npc_ask`, `exam_draft`) và đổi trạng thái sang `resumed`.
   - **Web PWA UI (`AiPracticeAndTutorScreen.tsx`, `aiBackupStore.ts`, `apiClient.ts`):**
     - Đồng bộ `SUBJECT_LIST` dùng chung `ALL_THPT_SUBJECTS` (12 môn).
     - Giao diện chỉ dùng tiếng Việt tự nhiên cho học sinh (không từ kỹ thuật). Hiện trạng thái lượt, nút xem **Nguyên tắc trợ giảng**, auto-save khi gần hết lượt và thẻ **Tự làm tiếp khi hồi lượt**.

2. **4 trạng thái UI:**
   - **Đang tải:** Khóa nút thao tác tránh bấm đúp, hiện `"Đang gửi..."` / `"Đang tiếp tục bài đã lưu..."`.
   - **Chưa có dữ liệu / lượt còn nhiều:** Chỉ hiện thanh trạng thái gọn nhẹ + nút xem nguyên tắc.
   - **Gần hết / hết lượt / mất mạng:** Tự lưu vào cả `localStorage` và DB backup, hiện hộp thông báo ấm áp kèm bộ đếm chờ hồi lượt.
   - **Dữ liệu dài / bấm liên tục:** Dùng `clientBackupId` idempotent, cắt gọn mô tả <= 120 ký tự trên thẻ mobile.

3. **Điểm mù / Rủi ro:**
   - Lệch giờ máy khách vs server → tính bằng cả `retryAfterSeconds` và xác nhận `GET /v1/ai/quota-status` trước khi `resume`.
   - Vòng lặp retry vô tận khi upstream vẫn `429` → backend trả `still_waiting` + lùi `resume_after_iso`, giữ nguyên backup; frontend khóa cooldown >= 20s/lần.
   - Owner isolation & ảnh riêng tư → mọi route `/v1/ai/backups*` check `user_id` từ token (test A/B) và không lưu ảnh base64 thô lên server backup.

## Acceptance Criteria
- **AC-1:** Tập trung toàn bộ AI system prompts vào `ai_system_prompts.py` và nối vào `gemini_service.py` + `question_generator.py`.
- **AC-2:** Có bảng `ai_work_backups` + `ai_quota_counters` (migration `0019`), endpoint `GET /v1/ai/quota-status`, `GET/POST /v1/ai/backups`, `POST /v1/ai/backups/{id}/resume`, `DELETE /v1/ai/backups/{id}` có kiểm tra owner A/B và tự backup khi gặp `429`/near-limit rồi tự chạy tiếp khi hồi quota.
- **AC-3:** Web PWA `AiPracticeAndTutorScreen.tsx` dùng đủ 12 môn `ALL_THPT_SUBJECTS`, hiển thị nguyên tắc trợ giảng + thanh trạng thái lượt + auto-backup + auto-resume bằng tiếng Việt tự nhiên không có từ kỹ thuật.
