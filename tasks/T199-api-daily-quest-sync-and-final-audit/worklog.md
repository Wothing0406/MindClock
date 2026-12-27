# Nhật ký làm việc — T199

- **2026-12-28:** Khởi tạo folder task `T199` trước khi sửa code.
- Thêm `GET /v1/sync/daily-quests` & `POST /v1/sync/daily-quests/claim` trong `services/api/app/routes/v1.py`, test trong `test_migration_0022_rank_sync.py`, cập nhật `docs/00-start/01-hien-trang.md`.
- **Lỗi gặp & cách sửa:** `pytest` bắt `NameError: name 'utc_now' is not defined` tại `services/api/app/routes/v1.py:6845` → import `utc_now` từ `app.db.models` và chạy lại `10/10 passed`.
- Chạy kiểm toán chéo toàn stack (`pytest`, `vitest`, `tsc -b && vite build`, `flutter analyze`, banned-jargon scan, `check_task_records.py`). Ghi nhận trung thực 1 test cũ ngoài phạm vi `t169.test.tsx:293`.
