# Bàn giao — T189

- **Trạng thái cuối:** `done` (backend + Web PWA + tests đạt).
- **Thay đổi chính:**
  - Backend: `services/api/app/db/models.py` (`StudySprint`, `StudySprintDay`, `GroupAlarmEnrollment`), `services/api/alembic/versions/0021_study_sprints_and_alarm_sync.py`, `services/api/app/services/sprint_scheduler_service.py`, `services/api/app/services/matrix_ingestion_service.py` (hook `detach_sprints_for_matrix`), `services/api/app/schemas.py`, `services/api/app/routes/v1.py`, `services/api/tests/test_t189_group_sprint_alarm_sync.py`.
  - Web PWA: `apps/ios-pwa/src/types.ts`, `apps/ios-pwa/src/lib/apiClient.ts`, `apps/ios-pwa/src/components/ExamMatrixVaultPanel.tsx`.
- **Test / Ngày / Môi trường:**
  - 2026-12-19 (Python 3.13.11 SQLite test DB): `2 passed, 1 warning in 6.40s`.
  - 2026-12-19 (Node/Vite/Vitest): `vite build` clean (66 modules), `8 passed (8)` files / `27 passed (27)` tests.
- **Rủi ro / lưu ý triển khai:**
  - Chưa chạy `alembic upgrade head` (`0021`) trên PostgreSQL VPS thật.
  - Cần kiểm tra chuông offline trên máy Android thật (`AlarmRingService`) sau khi đồng bộ bảng `alarms`.
- **Điểm tiếp tục chính xác:** Bắt đầu `T186` (`tasks/T186-alarm-3-touchpoint-boss-matrix/`) — mở rộng `THPT_SUBJECT_BOSS_ROSTER` đủ 12 môn (`CONG_NGHE_CN` / `CONG_NGHE_NN`), `POST /v1/matrices/{id}/checkpoint-question` (3 điểm chạm `unlock|mid_check|end_test`) và `mid_check` trên Web PWA.
