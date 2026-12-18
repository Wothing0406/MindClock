# Kế hoạch thực hiện — T183

1. Tạo `services/api/app/services/ai_system_prompts.py` chuẩn hóa toàn bộ System Prompt & Role Summary cho học sinh (`tutor_socratic`, `exam_generator`, `vision_grader`, `cafe_npc`, `study_planner_ocr`).
2. Thêm model `AiWorkBackup`, `AiQuotaCounter` trong `services/api/app/db/models.py`, cấu hình quota trong `config.py`, và migration `services/api/alembic/versions/0019_ai_quota_and_backups.py`.
3. Tạo `services/api/app/services/ai_quota_backup_service.py`, nối vào `gemini_service.py`, `question_generator.py`, và `routes/v1.py`.
4. Tạo `apps/ios-pwa/src/lib/aiBackupStore.ts`, cập nhật `types.ts`, `apiClient.ts`, và `AiPracticeAndTutorScreen.tsx` (12 môn `ALL_THPT_SUBJECTS` + Nguyên tắc trợ giảng + Banner gần hết lượt + Auto-backup + Auto-resume).
5. Viết test `services/api/tests/test_t183_ai_prompts_quota_backup.py` và test Web PWA trong `apps/ios-pwa/src/__tests__/t183AiQuotaBackup.test.tsx`; chạy kiểm tra toàn stack và push lên `origin/main`.
