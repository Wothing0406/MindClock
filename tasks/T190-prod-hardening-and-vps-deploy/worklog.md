# Nhật ký thực hiện — T190

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-19 | Phát hiện `postgres-backup` nằm sai dưới `networks:` trong `docker-compose.selfhost.yml`. | Indentation sai. | Di chuyển vào `services:`, thêm Redis multi-worker helpers, nối `PixelStudyReceiptCard` & `fetchLobbyMatrixTemplates`. | `COMPOSE_CONFIG_OK`, `pytest` `5 passed`, `vitest` `10/10 (31 tests)`, `legacy-scan` `0 findings`. | Push `6d4b5c7`. |
| 2 / 2026-12-19 | Deploy lần 1 fail: `ProgrammingError: column "subject_code" does not exist` trên `alarms` (`0018`). | `0018` chỉ check `has_table`, không check cột `subject_code`. | Kiểm `cols = {c['name'] for c in inspector.get_columns(table_name)}` trước khi `UPDATE`. | Commit `1306ca0`, rebuild VPS. | Sang lỗi kế tiếp. |
| 3 / 2026-12-19 | Deploy lần 2 fail: `StringDataRightTruncation: value too long for type character varying(32)` cho `0018_split_cong_nghe_and_web_push`. | Cột `alembic_version.version_num` mặc định `VARCHAR(32)` trên PostgreSQL. | Mở rộng lên `VARCHAR(64)` trong `services/api/alembic/env.py`. | Commit `ec8dba2`, rebuild VPS: **7/7 container UP, `0021 (head)`, health `ok`**. | Hoàn tất deploy Production! |
