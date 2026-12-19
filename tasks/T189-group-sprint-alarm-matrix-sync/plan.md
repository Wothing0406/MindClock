# Kế hoạch triển khai — T189

1. [x] Tạo model & Alembic migration `0021_study_sprints_and_alarm_sync.py` cho `study_sprints`, `study_sprint_days`, `group_alarm_enrollments`.
2. [x] Xây `services/api/app/services/sprint_scheduler_service.py` (tự rải lịch 70/30 tới `exam_date`, kiểm `track_key`, phát hiện trùng giờ báo thức ±15p, xin dời ca chung ≥ 30p tối đa 2/tuần, không thưởng chuỗi sau `23h30`, dọn chuông khi archive Ma trận hoặc rời nhóm).
3. [x] Nối hook `detach_sprints_for_matrix` vào `archive_and_clean_matrix`.
4. [x] Thêm 5 endpoint: `POST /v1/groups/{group_id}/sprints`, `POST /v1/sprints/{sprint_id}/enroll`, `POST /v1/sprints/{sprint_id}/reschedule`, `GET /v1/sprints/{sprint_id}/board`, `POST /v1/sprints/{sprint_id}/leave`.
5. [x] Nối API client + nút `Lập chặng nhóm` / `Nhận lịch nhóm` trong `ExamMatrixVaultPanel.tsx` trên Web PWA.
6. [x] Chạy test pytest backend và build/test Web PWA.
