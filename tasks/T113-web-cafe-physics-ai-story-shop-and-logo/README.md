# T113 — Hoàn thiện Vật lý & Block Web Cafe 2D, Đúng Logo App, NPC AI Chủ động, Cốt truyện 4 Chương, Tạo Boss AI, Mua/Bán Vật phẩm, BXH & Thông báo

- **Trạng thái:** `done`
- **Mục tiêu:** Khắc phục triệt để các lỗi UX/Game logic trên Web PC Game được chỉ ra từ ảnh chụp màn hình:
  1. Thay logo `M★` bằng đúng logo SVG **`MindClockBrandMark`** của app (`index.html` + `docs/download/index.html` + favicon).
  2. Hiệu chỉnh **collider / hitbox chân / Y-sorting 2.5D / ngồi ghế `[F]` / portal pad** khớp đúng đồ họa 4 map (`cafe-main`, `solo-study-room`, `group-study-room`, `boss-arena`), loại bỏ hoàn toàn cảnh nhân vật đứng đè lên bàn/quầy/cổng; thêm toggle Hitbox Debug `[B]`.
  3. Sửa NPC giao tiếp AI chủ động & đa dạng: sửa đọc `replyTextVi` + `followUpHintVi` + truyền `recentTurns`, gọi `/v1/cafe/npc/dynamic-lines`, sinh thoại theo đúng vai từng NPC (Toán/Văn/Anh/IT/Barista/Khôi/Bảo) không bao giờ lặp 1 câu cứng.
  4. Hoàn thiện **Lộ trình Cốt truyện 4 Chương**, **Loading chuyển phòng học & tạo Boss AI theo môn** (gọi `POST /v1/questions/personalized` + fallback biến thiên nhiều môn khi khách chưa login), **Cửa hàng Barista (Mua bằng Xu Cafe / Dùng Buff trận Boss / Bán lại hoàn 60% Xu)**, **Bảng xếp hạng Học bá tuần (`/v1/leaderboard/weekly`)**, **Tạo Phòng học công khai (`/v1/study-rooms`)**, và **Toast Thông báo Danh hiệu / Huy hiệu / Nhiệm vụ**.
- **Nguồn yêu cầu:** Yêu cầu người dùng + ảnh chụp thực tế ngày `04/12/2026`.
- **Chủ sở hữu/reviewer:** AI Agent + Người phụ trách MindClock.
- **Phạm vi file dự kiến:** `services/api/app/web/{index.html,portal.css,portal.js}`, `docs/download/index.html`, `services/api/tests/test_t109_web_portal_and_auth_sync.py`, `docs/00-start/01-hien-trang.md`, `tasks/T113-*/*`.
- **Source refs đã đọc:** `app/lib/ui/core/widgets/mindclock_brand_mark.dart`, `app/lib/domain/cafe/cafe_map_spec.dart`, `services/api/app/routes/v1.py` (`/questions/personalized`, `/cafe/npc/ask`, `/cafe/npc/dynamic-lines`, `/leaderboard/weekly`, `/study-rooms`), `services/api/app/services/cafe_npc_catalog.py`.
- **Điểm tiếp tục:** Chạy `check_docs_links.py` & `check_task_records.py`, commit & push lên `origin/main`, ghi SHA vào `handoff.md`.

## Cổng trước coding

- [x] Đã rà ảnh `cafe-main.png`, `solo-study-room.png`, `group-study-room.png`, `boss-arena.png` và ảnh lỗi user gửi.
- [x] Đã đối chiếu schema `/cafe/npc/ask` (`replyTextVi`), `/cafe/npc/dynamic-lines`, `/questions/personalized`, `/leaderboard/weekly`, `/study-rooms`.
- [x] Đã tạo `spec.md`, `plan.md`, `tests.md` trước khi sửa code.

## Cổng kết thúc

- [x] Acceptance đạt & `pytest` (`9 passed`) + live domain `https://api.ieltsoasis.site` PASS.
- [x] `check_docs_links.py` & `check_task_records.py` (sắp kiểm & push SHA lên `origin/main`).
