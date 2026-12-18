# Bàn giao nhiệm vụ — T183

- **Trạng thái cuối:** `done`
- **Đã làm:**
  1. Gom toàn bộ system prompt 5 vai trò AI (`tutor_socratic`, `exam_generator`, `vision_grader`, `cafe_npc`, `study_planner_ocr`) vào [ai_system_prompts.py](file:///c:/Users/QuangDev/Downloads/Projects/web/MindClock/services/api/app/services/ai_system_prompts.py) và nối vào [gemini_service.py](file:///c:/Users/QuangDev/Downloads/Projects/web/MindClock/services/api/app/services/gemini_service.py) + [question_generator.py](file:///c:/Users/QuangDev/Downloads/Projects/web/MindClock/services/api/app/services/question_generator.py).
  2. Tạo bảng `ai_quota_counters` & `ai_work_backups` ([models.py](file:///c:/Users/QuangDev/Downloads/Projects/web/MindClock/services/api/app/db/models.py), migration [0019_ai_quota_and_backups.py](file:///c:/Users/QuangDev/Downloads/Projects/web/MindClock/services/api/alembic/versions/0019_ai_quota_and_backups.py)) cùng [ai_quota_backup_service.py](file:///c:/Users/QuangDev/Downloads/Projects/web/MindClock/services/api/app/services/ai_quota_backup_service.py) và các route `/v1/ai/quota-status`, `/v1/ai/backups`, `/v1/ai/backups/{id}/resume` trong [v1.py](file:///c:/Users/QuangDev/Downloads/Projects/web/MindClock/services/api/app/routes/v1.py).
  3. Cập nhật Web PWA ([aiBackupStore.ts](file:///c:/Users/QuangDev/Downloads/Projects/web/MindClock/apps/ios-pwa/src/lib/aiBackupStore.ts), [apiClient.ts](file:///c:/Users/QuangDev/Downloads/Projects/web/MindClock/apps/ios-pwa/src/lib/apiClient.ts), [AiPracticeAndTutorScreen.tsx](file:///c:/Users/QuangDev/Downloads/Projects/web/MindClock/apps/ios-pwa/src/components/AiPracticeAndTutorScreen.tsx)): đồng bộ 12 môn `ALL_THPT_SUBJECTS`, thêm nút xem **Nguyên tắc**, thanh báo gần hết lượt, auto-save `exam_draft` và auto-resume khi lượt hồi.
  4. Cập nhật tài liệu [06-ai-va-cham-bai.md](file:///c:/Users/QuangDev/Downloads/Projects/web/MindClock/docs/02-engineering/06-ai-va-cham-bai.md).
- **Test đã chạy:**
  - Backend API `pytest`: `11 passed, 1 warning in 31.72s` (`test_t183_ai_prompts_quota_backup.py` + `T182/T180/T179/T178/T177/T131`).
  - Web PWA `tsc -b && vite build` + `vitest run --run`: `7 passed (7) / 26 passed (26)`, `modern-web-guidance`: `0 findings` (`39` files).
  - BFF `ios_web_api` `pytest`: `8 passed` (chạy trước khi thêm code Web PWA/T183, không sửa BFF ở T183).
- **Test chưa chạy/giới hạn:** Chưa chạy `alembic upgrade head` trên Postgres VPS thực; các test AI dùng `gemini_mock_mode=True` và `MockTransport` cho ca `429`.
- **Rủi ro còn lại:** Khi deploy lên VPS cần chạy `alembic upgrade head` để áp dụng migration `0018` và `0019`.
- **Điểm tiếp tục chính xác:** Mở [0019_ai_quota_and_backups.py](file:///c:/Users/QuangDev/Downloads/Projects/web/MindClock/services/api/alembic/versions/0019_ai_quota_and_backups.py) khi deploy VPS và chạy `alembic upgrade head`.
- **Git:** nhánh `main`, commit task `37ff82465715db1c8a7a2ebb2cbe448f0f0f1af3` (`37ff824`), đã xác minh push trên `origin/main`.
