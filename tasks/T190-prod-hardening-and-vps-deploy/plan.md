# Kế hoạch triển khai — T190

1. [x] Sửa `deploy/selfhost/docker-compose.selfhost.yml` (di chuyển `postgres-backup` vào `services:`).
2. [x] Thêm Redis helper (`redis_mark_once`, `redis_append_json_list`, `redis_get_json_list`) trong `redis_runtime.py` và nối vào `post_matrix_checkpoint_question` + `group_pixel_chat`.
3. [x] Nối `PixelStudyReceiptCard` vào `FocusShiftScreen.tsx` và `fetchLobbyMatrixTemplates` vào `ExamMatrixVaultPanel.tsx`.
4. [x] Chạy full test (`pytest`, `build`, `vitest`, `legacy-scan`, `docker compose config`), commit & push `origin/main`.
5. [x] Sửa 2 lỗi migration thật trên PostgreSQL Production (`0018`: thiếu check cột `subject_code`; `env.py`: mở rộng `alembic_version.version_num` lên `VARCHAR(64)`).
6. [x] Deploy lên VPS `100.127.204.9` (`/home/quang/MindClock`), backup DB trước migrate, xác nhận Alembic `0021_study_sprints_and_alarm_sync (head)`, tất cả container `healthy` và endpoint origin live.
