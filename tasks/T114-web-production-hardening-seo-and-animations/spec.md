# Đặc tả T114 — Web Production Hardening & Animations

## Acceptance Criteria
- **AC-01 (Env & Security Headers + GZip):** `https://api.ieltsoasis.site/demo` và `/product` trả `404` khi `APP_ENV=production`; mọi response Web/API mang `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy`, và HTML mang `Content-Security-Policy`; bật `GZipMiddleware`.
- **AC-02 (Rate Limiting bảo vệ Auth & Gemini AI):** Khi `rate_limit_enabled=True` và vượt ngưỡng request/phút theo IP, các route `/v1/auth/*`, `/v1/cafe/npc/*`, `/v1/questions/personalized` trả HTTP `429` chuẩn `{ "error": { "code": "RATE_LIMITED", ... } }` kèm `Retry-After`.
- **AC-03 (SEO, Cache & APK Offload + Backup):** Có `/robots.txt`, `/sitemap.xml`, asset CSS/JS dùng `?v=t114` với `Cache-Control: public, max-age=300`, tùy chọn `APK_DOWNLOAD_REDIRECT_URL` trả `302`, và script `scripts/backup_postgres.ps1`.
- **AC-04 (Animation Web & Game 2D):** Hero Ken Burns nhẹ, UI reveal/toast/dialog mượt, Canvas có bóng chân + nhịp thở idle + bụi bước chân + vệt đạn & nổ hạt khi đánh Boss + micro-shake, tắt khi bật `prefers-reduced-motion`.
