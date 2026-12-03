# T107 — Đấu Rank Mùa Giải 1v1/2v2, BXH Thi Đua Bạn Bè & Mở Khóa Trang Phục/Danh Hiệu

- **Trạng thái:** `planned`
- **Mục tiêu:** Mở đấu Rank công bằng theo môn & lớp (`Sơ Học` → `Bình Minh` 7 bậc) kết nối PostgreSQL `/v1/pvp/*` và `/v1/leaderboard/weekly`, thi đua nhóm/lớp học không dựa vào giờ dậy, cùng cửa hàng mở khóa 6 preset trang phục (`user_f_*`, `user_m_*`) & 8 huy hiệu thành tựu bằng `Xu Cafe`.
- **Nguồn yêu cầu:** [07-lo-trinh-chon-tuong-boss-rank-va-hieu-ung-chieu.md](../../docs/04-game/07-lo-trinh-chon-tuong-boss-rank-va-hieu-ung-chieu.md), [01-pvp-gdd.md](../../docs/04-game/01-pvp-gdd.md).
- **Chủ sở hữu/reviewer:** MindClock Team
- **Phạm vi file dự kiến:** `services/api/app/{routes/v1.py,services/pvp_match_service.py}`, `app/lib/ui/features/arena/`, `app/test/t107_*`.
- **Liên quan:** `T105`, `T106`.
- **Source refs đã đọc:** `services/api/app/routes/v1.py`, `app/lib/domain/game/arena_lobby_models.dart`.
- **Điểm tiếp tục:** Thực hiện sau `T106`, kiểm chứng 2–4 máy thật theo `AGENTS.md §3` trước khi bật cờ Ranked.
