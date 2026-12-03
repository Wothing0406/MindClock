# Bàn giao T113

- **Trạng thái cuối:** `done`
- **Commit & Remote đã xác minh:** nhánh `main`, commit `ac8813c139c82198905bad3e95291541c2438962` (`origin/main` khớp `ac8813c`).
- **Thay đổi chính:**
  - `services/api/app/web/index.html`, `docs/download/index.html`, `services/api/app/web/portal.css`: thay badge chữ `M★` bằng đúng SVG `MindClockBrandMark` (`512x512`) và favicon SVG; bổ sung banner Cốt truyện 4 Chương, Overlay Loading chuyển map/tạo câu Boss, nút Ngồi ghế `[F]`, Hitbox Debug `[B]`, modal Cửa hàng Barista, modal Bảng xếp hạng Tuần, nút `+ Tạo Phòng học` và `toast-stack`.
  - `services/api/app/web/portal.js`: hiệu chỉnh 4 map `960x540` (`cafe-main`, `solo-study-room`, `group-study-room`, `boss-arena`) hết cảnh đứng đè bàn/quầy/cổng, thêm Y-sorting 2.5D, corner nudge có clamp tường, ngồi ghế `[F]`, sửa payload `questionText` + response `replyTextVi` + `recentTurns` + `/v1/cafe/npc/dynamic-lines` (`cafe_greeting`, `deep60_pass`, `break5m_ask`), Boss AI `/v1/questions/personalized` + fallback đa môn, Shop Mua/Dùng Buff/Bán lại 60% Xu Cafe, Cốt truyện 4 chương, BXH tuần `/v1/leaderboard/weekly`, tạo phòng `/v1/study-rooms`.
  - `services/api/tests/test_t109_web_portal_and_auth_sync.py`: bổ sung assertion T113 (`brand__svg`, không `M★`, DOM IDs mới, `questionText:`, `replyTextVi`, các endpoints AI/BXH).
- **Kiểm chứng (`04/12/2026`, host Windows + Docker `api-api-1`):**
  - `node --check services/api/app/web/portal.js`: OK; kiểm tra collider/spawn/NPC trên 4 map: 0 overlap.
  - `pytest`: `9 passed, 0 failed` (`test_t109_web_portal_and_auth_sync.py`, `test_t088_release_gates.py`, `test_t085_profile_showcase_and_weekly_leaderboard.py`, `test_cafe_npc_gemini.py`).
  - Live `https://api.ieltsoasis.site`: `/`, `/download` có `brand__svg` (không `M★`), `/v1/cafe/npc/ask` + `/v1/cafe/npc/dynamic-lines` + `/v1/questions/personalized` (`ai_personalized_draft`) + `/v1/leaderboard/weekly` + DB sync & `DELETE /v1/me` cleanup đều PASS.
- **Rủi ro / Giới hạn còn lại:**
  - Chưa chạy trình duyệt headless/Chrome DevTools visual click-through trên canvas sau sửa để chụp ảnh xác nhận pixel mắt người dùng (mới verify tọa độ collider bằng Node script, `pytest` và live HTTP E2E).
  - Túi đồ & Xu Cafe trên Web hiện lưu `localStorage` phía client (`mindclock_web_shop_v1`) khi chưa có bảng economy riêng ở PostgreSQL; XP/Study Session/Profile/Rooms đã đồng bộ PostgreSQL thật.
- **Điểm tiếp tục:** Kiểm tra `check_docs_links.py` & `check_task_records.py`, commit & push lên `origin/main` rồi ghi SHA vào đây.
