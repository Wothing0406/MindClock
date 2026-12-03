# Bàn giao T114

- **Trạng thái cuối:** `done`
- **Commit & Remote đã xác minh:** nhánh `main`, commit `27c028d9ca944be39eb92c0e683e094e3cf883d9` (`origin/main` khớp `27c028d`).
- **Thay đổi chính:**
  - `services/api/app/{config.py,main.py,web_portal.py}`: bật `GZipMiddleware(minimum_size=500)`, Security Headers (`CSP`, `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`, `Referrer-Policy`, `Permissions-Policy`), Sliding-Window Rate Limiter cho `/v1/auth/*` (`30/phút`) & Gemini AI endpoints (`40/phút`), `/robots.txt`, `/sitemap.xml`, cache-busting `?v=t114` (`public, max-age=300`), optional `APK_DOWNLOAD_REDIRECT_URL` CDN `302`.
  - `services/api/.env` (host runtime): đổi `APP_ENV=production` và thêm `https://api.ieltsoasis.site` vào `CORS_ALLOW_ORIGINS`.
  - `scripts/backup_postgres.ps1`: script `pg_dump` volume PostgreSQL gọn nhẹ.
  - `services/api/app/web/{index.html,portal.css,portal.js}`: thiết kế animation Hero Ken Burns (`heroDrift`), hover/pop mượt cho dialog/toast/buttons, shake khi trúng chiêu Boss, Canvas ground shadows, idle breathing bobbing, bụi bước chân, vệt sao đường đạn & nổ hạt 2D (`spawnParticles`) kèm tôn trọng `prefers-reduced-motion`.
- **Kiểm chứng (`04/12/2026`):**
  - `node --check services/api/app/web/portal.js`: OK; `pytest -q`: `36 passed, 1 warning in 34.61s`.
  - Live `https://api.ieltsoasis.site`: `/demo=404`, `/product=404`, `/robots.txt=200`, `/sitemap.xml=200`, Security Headers, AI NPC/Boss & DB sync cleanup đều PASS.
- **Rủi ro / Giới hạn còn lại:**
  - Rate limiter dùng sliding-window trong bộ nhớ (phù hợp 1 Uvicorn worker hiện tại; nếu scale nhiều worker/container cần chuyển sang Redis).
  - Animation mới xác minh qua `node --check`, `pytest` CSS/JS checks & HTTP live; chưa mở trình duyệt trực quan chụp frame animation thực tế.
  - Túi đồ & Xu Cafe Web vẫn lưu `localStorage`; APK vẫn stream từ server trừ khi cấu hình `APK_DOWNLOAD_REDIRECT_URL` trỏ sang GitHub Releases/R2 sau khi phát hành tag mới.
- **Điểm tiếp tục:** Chạy `check_docs_links.py` & `check_task_records.py`, commit & push lên `origin/main`, cập nhật SHA thực vào đây.
