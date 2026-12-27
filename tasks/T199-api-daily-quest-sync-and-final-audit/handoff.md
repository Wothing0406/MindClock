# Bàn giao nhiệm vụ — T199

- **Trạng thái cuối:** `done`
- **Thay đổi:** `services/api/app/routes/v1.py` (`GET /v1/sync/daily-quests`, `POST /v1/sync/daily-quests/claim`), `services/api/tests/test_migration_0022_rank_sync.py`, `docs/00-start/01-hien-trang.md`.
- **Test đã chạy (2026-12-28):** `pytest` `10/10 passed`; `tsc -b && vite build` `2.03s`; `vitest` `34/35` (`1` lỗi cũ ở `t169.test.tsx:293`); `flutter analyze` `No issues found!`; quét từ cấm `0 hits`; `check_task_records.py` OK.
- **Rủi ro / Chưa làm:** chưa nối UI Web/Flutter/Godot gọi `/v1/sync/daily-quests` online; chưa sửa locator `Cài đặt` ở `t169.test.tsx:293`; chưa deploy VPS & chưa chạm `GEMINI_API_KEY` của MindClock.
- **Điểm tiếp tục chính xác:** (1) sửa `t169.test.tsx:293`, (2) nối Godot/Web/Flutter vào `/v1/sync/daily-quests` và kiểm trực tiếp với JWT online.
