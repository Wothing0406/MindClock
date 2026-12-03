# T114 — Chuẩn hoá Production Web Server (Security Headers, GZip, Rate Limit, SEO/Cache, Env Production) & Thiết kế Animation Web + Game

- **Trạng thái:** `done`
- **Mục tiêu:** Vá các lỗ hổng vận hành web production được chỉ ra và nâng cấp animation Web Portal + 2D Game:
  1. Bật `GZipMiddleware`, Security Headers (`CSP`, `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`, `Permissions-Policy`), hỗ trợ `APK_DOWNLOAD_REDIRECT_URL`, `/robots.txt`, `/sitemap.xml`, cache-busting `?v=t114` & chuyển `.env` live sang `APP_ENV=production` (tắt `/demo`, `/product`).
  2. Thêm Rate Limiter gọn nhẹ không phụ thuộc ngoài cho `/v1/auth/*` và endpoints Gemini AI (`/v1/cafe/npc/*`, `/v1/questions/personalized`), đọc header `CF-Connecting-IP`/`X-Forwarded-For`, trả `429 RATE_LIMITED`.
  3. Thiết kế animation mượt (CSS Rockstar dusk reveal, Ken Burns nhẹ, Dialog/Toast pop, Boss hit shake + Canvas ground shadows, idle breathing bob, footstep dust, projectile trail & particle explosion) tôn trọng `prefers-reduced-motion`.
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày `04/12/2026` (`/ponytail`).
- **Chủ sở hữu/reviewer:** AI Agent + Người phụ trách MindClock.
- **Phạm vi file dự kiến:** `services/api/app/{config.py,main.py,web_portal.py}`, `services/api/app/web/{index.html,portal.css,portal.js}`, `services/api/tests/test_t109_web_portal_and_auth_sync.py`, `scripts/backup_postgres.ps1`, `docs/00-start/01-hien-trang.md`, `tasks/T114-*/*`.
- **Source refs đã đọc:** `services/api/app/{main.py,web_portal.py,config.py,db/base.py}`, `services/api/Dockerfile`, `services/api/docker-compose.yml`, `services/api/app/web/{index.html,portal.css,portal.js}`.
- **Điểm tiếp tục:** Kiểm tra links/task records, commit & push lên `origin/main` và ghi SHA vào `handoff.md`.

## Cổng trước coding

- [x] Đã kiểm tra cấu hình thực tế `main.py`, `web_portal.py`, `Dockerfile`, `.env` (`APP_ENV=development` trước sửa).
- [x] Đã tạo `spec.md`, `plan.md`, `tests.md` trước khi sửa code.

## Cổng kết thúc

- [x] `pytest` (`36 passed`), `check_docs_links.py`, `check_task_records.py` & live HTTPS `https://api.ieltsoasis.site` (`/demo=404`, headers, rate limit, SEO, animations) PASS.
- [x] Đã chuẩn bị commit & push `origin/main`, ghi SHA vào `handoff.md`.
