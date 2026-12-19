# Kế hoạch triển khai — T190

1. Sửa `deploy/selfhost/docker-compose.selfhost.yml` (di chuyển `postgres-backup` vào `services:`).
2. Thêm Redis helper (`redis_mark_once`, `redis_append_json_list`, `redis_get_json_list`) trong `redis_runtime.py` và nối vào `post_matrix_checkpoint_question` + `group_pixel_chat`.
3. Nối `PixelStudyReceiptCard` vào `FocusShiftScreen.tsx` và `fetchLobbyMatrixTemplates` vào `ExamMatrixVaultPanel.tsx`.
4. Chạy full test (`pytest`, `build`, `vitest`, `legacy-scan`, `docker compose config`), commit & push `origin/main`.
5. SSH VPS `100.127.204.9`, pull code, rebuild & restart stack, kiểm tra Alembic `0021` + health live.
