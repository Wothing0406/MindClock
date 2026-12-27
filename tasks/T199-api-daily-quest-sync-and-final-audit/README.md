# T199 — API đồng bộ nhiệm vụ hằng ngày & Kiểm toán chéo toàn dự án

- **Trạng thái:** `done`
- **Mục tiêu:** Đóng nốt khoảng trống cuối của migration `0022` bằng 2 endpoint `GET /v1/sync/daily-quests` và `POST /v1/sync/daily-quests/claim` (cô lập owner từ token, chống nhận trùng idempotent, cộng Xu thật vào `UserWallet` + `WalletLedger` trong cùng transaction), cập nhật `docs/00-start/01-hien-trang.md`, và chạy kiểm thử chéo toàn stack (`pytest`, Godot, Web `vitest` + build, Flutter `analyze`, `check_task_records.py`).
- **Nguồn yêu cầu:** Yêu cầu `/goal` ngày `28/12/2026`.
- **Chủ sở hữu/reviewer:** AI Agent + User review.
- **Phạm vi file dự kiến:** `services/api/app/routes/v1.py`, `services/api/tests/test_migration_0022_rank_sync.py`, `docs/00-start/01-hien-trang.md`, `tasks/T199-api-daily-quest-sync-and-final-audit/*`.
- **Liên quan:** `T196`, `T197`, `T198`, migration `0022`.
- **Source refs đã đọc:** `services/api/app/db/models.py:775-810`, `1318-1340`; `services/api/app/routes/v1.py:6675-6860`; `services/api/tests/test_migration_0022_rank_sync.py`.
- **Điểm tiếp tục:** Đã xong toàn bộ gói `T196–T199`; mục tiếp theo nên làm là sửa assertion cũ trong `apps/ios-pwa/src/__tests__/t169.test.tsx:293` (`Cài đặt`) và nối UI Web/Flutter gọi `/v1/sync/daily-quests`.

## Cổng trước coding
- [x] Đã xác nhận schema `DailyQuestInstance`, `UserWallet`, `WalletLedger`.
- [x] `spec.md`, `plan.md`, `tests.md`, `worklog.md`, `handoff.md` tạo đủ trước khi sửa code.

## Cổng kết thúc
- [x] AC-01, AC-02, AC-03 đạt với test A/B + double-claim xanh (`10/10 passed`).
- [x] Kiểm toán chéo toàn stack đã chạy đầy đủ (ghi nhận trung thực 1 test cũ `t169.test.tsx:293` ngoài phạm vi).
- [x] `docs/00-start/01-hien-trang.md` cập nhật + commit/push `T199` xác minh trên `origin/main`.
