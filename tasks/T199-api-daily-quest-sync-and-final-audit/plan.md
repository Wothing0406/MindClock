# Kế hoạch thực hiện — T199

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Thêm `GET /v1/sync/daily-quests` & `POST /v1/sync/daily-quests/claim` trong `services/api/app/routes/v1.py` | Owner từ token, transaction ví + ledger idempotent | [x] |
| 2 | Bổ sung TC-01/02/03 trong `services/api/tests/test_migration_0022_rank_sync.py` | `pytest` pass | [x] |
| 3 | Cập nhật `docs/00-start/01-hien-trang.md` tóm tắt `T196–T199` | Link & số liệu đúng thực tế | [x] |
| 4 | Chạy full cross-stack audit (`pytest`, Godot, `vitest` + `vite build`, `flutter analyze`, `check_task_records.py`, check banned jargon) | Tất cả xong, ghi rõ 1 test cũ ngoài phạm vi | [x] |
| 5 | Cập nhật `T199` docs, commit/push & xác minh remote SHA | `origin/main` synced | [x] |
