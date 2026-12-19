# Bàn giao — T185

- **Trạng thái cuối:** `done` (backend + Web PWA + tests đạt 100%).
- **Thay đổi chính:**
  - Backend: `services/api/app/db/models.py` (`ExamMatrix`, `ExamMatrixCell`), `services/api/alembic/versions/0020_exam_matrices_and_vault.py`, `services/api/app/services/matrix_ingestion_service.py`, `services/api/app/schemas.py`, `services/api/app/routes/v1.py`, `services/api/tests/test_t185_matrix_anti_bypass_vault.py`.
  - Web PWA: `apps/ios-pwa/src/types.ts`, `apps/ios-pwa/src/lib/apiClient.ts`, `apps/ios-pwa/src/components/ExamMatrixVaultPanel.tsx`, `apps/ios-pwa/src/components/AiPracticeAndTutorScreen.tsx`, `apps/ios-pwa/src/__tests__/t185ExamMatrixVault.test.tsx`.
- **Test / Ngày / Môi trường:**
  - 2026-12-19 (Windows local, Python 3.13.11 SQLite test DB + mock Gemini): `5 passed, 1 warning in 11.57s`.
  - 2026-12-19 (Node/Vite/Vitest): `vite build` clean (66 modules), `8 passed (8)` files / `27 passed (27)` tests, `modern-web-guidance` `totalFindings: 0` (40 files).
- **Rủi ro / lưu ý triển khai:**
  - Chưa chạy `alembic upgrade head` (`0018`, `0019`, `0020`) trên PostgreSQL VPS thật. Cần chạy khi deploy.
  - Flutter mobile parity cho màn `Ma trận` sẽ nối ở đợt đồng bộ mobile tiếp theo.
- **Điểm tiếp tục chính xác:** Bắt đầu `T189` (`tasks/T189-group-sprint-alarm-matrix-sync/`) — bảng `study_sprints`, `study_sprint_days`, `group_alarm_enrollments` và `sprint_scheduler_service.py`.
