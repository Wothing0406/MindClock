# Kế hoạch thực hiện T114

| Bước | Việc làm và file dự kiến | Trạng thái |
| --- | --- | --- |
| 1 | Tạo task T114 từ chuẩn `_template` và chốt đặc tả AC | [x] |
| 2 | Bổ sung Security Headers, GZip, Rate Limiter, APK CDN flag, `/robots.txt`, `/sitemap.xml` trong `config.py`, `main.py`, `web_portal.py` + `scripts/backup_postgres.ps1` | [x] |
| 3 | Thiết kế & cài đặt animation CSS/Canvas trong `index.html`, `portal.css`, `portal.js` tôn trọng `prefers-reduced-motion` | [x] |
| 4 | Bổ sung test `test_t109_web_portal_and_auth_sync.py`, chạy `pytest`, đặt `APP_ENV=production` live, rebuild Docker & verify `https://api.ieltsoasis.site` + git push | [x] |
