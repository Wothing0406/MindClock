# Đặc tả nhiệm vụ — T199

## Vấn đề và kết quả mong muốn
Bảng `daily_quest_instances` đã có từ migration `0022` nhưng backend chưa có endpoint đọc/nhận thưởng cho 3 nhiệm vụ kiếm Xu hằng ngày (`practice_3`, `solo_focus`, `arena_match`). Cần bổ sung 2 endpoint an toàn transaction, cô lập A/B, cập nhật tài liệu hiện trạng và chạy kiểm toán chéo cuối cùng toàn repo.

## Phạm vi
- **Trong phạm vi:** `services/api/app/routes/v1.py`, `services/api/tests/test_migration_0022_rank_sync.py`, `docs/00-start/01-hien-trang.md`.
- **Ngoài phạm vi:** không deploy VPS, không gọi Gemini API của MindClock, không sửa schema migration đã phát hành.

## Yêu cầu kiểm chứng được
| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | User A gọi `GET /v1/sync/daily-quests?localDate=2026-12-28` | Tự khởi tạo đủ 3 nhiệm vụ (`practice_3`, `solo_focus`, `arena_match`), khớp định nghĩa Godot, trả đúng `success` & `data` | TC-01 |
| AC-02 | User A gọi `POST /v1/sync/daily-quests/claim` khi đủ `progress >= target`, rồi gọi lại lần 2 | Lần 1 cộng đúng `rewardCoins` vào `UserWallet` + ghi 1 dòng `WalletLedger`; lần 2 trả `alreadyClaimed: true`, `rewardCoins: 0`, không cộng trùng; user B không thấy trạng thái của A | TC-02 |
| AC-03 | Gọi claim khi chưa đủ `progress < target` hoặc `questId` không tồn tại | Trả `400` / `404` rõ ràng, không thay đổi ví Xu | TC-03 |
