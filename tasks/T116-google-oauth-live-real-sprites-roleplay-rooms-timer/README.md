# T116 — Nạp Google OAuth Client ID Live, Xóa Sprite Giả & Khung Xanh Debug, Hoàn thiện Roleplay + Chọn Nhân Vật + Chỉnh Giờ/Môn + Hub Phòng Học

- **Trạng thái:** `done`
- **Mục tiêu:** Giải quyết dứt điểm toàn bộ phản hồi thực tế từ ảnh chụp màn hình người dùng ngày `04/12/2026`:
  1. Nạp `GOOGLE_OAUTH_CLIENT_ID` thật vào `services/api/.env` để bật **Login with Google thật** trên `https://api.ieltsoasis.site`.
  2. Thay toàn bộ 3 NPC đang dùng sprite placeholder `~600B` 1 frame (`khoi-chuyen-sinh`, `ms-vy-anh`, `bao-thach-thuc`) bằng các nhân vật **16-frame pixel art thật** (`gia-huy`, `anh-hai-ly`, `thay-kien-toan` + đổi sprite Boss theo môn giữa `boss-dao-ham`, `boss-ngu-phap`, `boss-phan-ung`).
  3. Xóa các **khung chữ nhật xanh cyan** thô trên canvas (và dời cửa `Vào Phòng Solo` ra khỏi mặt bàn trái); thay bằng vòng sáng RPG mượt trên sàn và chỉ hiện khung collider khi bật `[B] Hitbox`.
  4. Biến Web PC Game thành trải nghiệm roleplay thực thụ: thanh chọn nhanh **6 nhân vật bằng ảnh thật**, **nút hành động Roleplay theo từng NPC** ngay trong khung thoại (Mở Quầy Mua/Bán từ Minh Barista, Mở Hub Phòng học từ Linh, Đấu Boss theo môn từ Thầy Kiên/Ông Hòa/Anh Hải Lý), **chỉnh thời lượng (`15/25/45/60p`) & chọn Môn học** cho bộ đếm giờ đồng bộ `/v1/study/sessions`, và **Hub Tạo / Tham gia Phòng học (`#room-hub-dialog`)** ngay từ Game HUD.
- **Nguồn yêu cầu:** Yêu cầu người dùng + 2 ảnh chụp thực tế ngày `04/12/2026`.
- **Chủ sở hữu/reviewer:** AI Agent + Người phụ trách MindClock.
- **Phạm vi file dự kiến:** `services/api/.env` (host runtime, gitignored), `services/api/app/web/{index.html,portal.css,portal.js}`, `services/api/tests/test_t109_web_portal_and_auth_sync.py`, `docs/00-start/01-hien-trang.md`, `tasks/T116-*/*`.
- **Source refs đã đọc:** `services/api/app/web/{index.html,portal.css,portal.js}`, kiểm kê toàn bộ 19 folder `app/assets/cafe_v2/characters/*`.
- **Điểm tiếp tục:** Kiểm tra links/task records, commit & push lên `origin/main`, ghi SHA vào `handoff.md`.

## Cổng trước coding

- [x] Đã kiểm kê kích thước và số frame toàn bộ 19 nhân vật trong `app/assets/cafe_v2/characters/` (phát hiện 8 sprite giả `~600B` 1 frame vs 11 sprite thật `5–17 KB` 16–21 frame).
- [x] Đã tạo `spec.md`, `plan.md`, `tests.md` trước khi sửa code.

## Cổng kết thúc

- [x] `node --check`, script kiểm collider & sprite thật (`0 errors`), `pytest` (`6 passed`), live `https://api.ieltsoasis.site` (`googleEnabled=true`), `check_docs_links.py`, `check_task_records.py` PASS.
- [x] Chuẩn bị commit & push `origin/main`, ghi SHA vào `handoff.md`.
