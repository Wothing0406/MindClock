# Handoff — T194 Product Reset & Full Audit

- **Trạng thái:** `done` — đã commit & push **`0b95577`** lên `origin/main` và deploy live thành công lên VPS `100.127.204.9` (2026-12-20).
- **Đã đạt:** 7/7 container healthy, `alembic 0021 (head)`, backup `/tmp/mindclock_pre_t194.sql.gz` (`214K`), `webBuildId = minWebBuildId = 2026.12.19-t194`, `sw.js = mindclock-ios-shell-v18`, Godot WebGL2 mới live (`index.html` 200 OK), APK `0.3.0+3` live (`content-length: 91470238`).
- **Điểm tiếp tục:** Người dùng mở Cloudflare Dashboard của `mindclock.online` → Security/WAF → thêm rule **Skip** cho `/v1/*` và `/download/*` (vì public `https://mindclock.online/v1/health` vẫn trả `403 Cf-Mitigated: challenge`), sau đó kiểm thử thực tế trên trình duyệt & máy Android.
- **Cần người dùng thao tác thủ công:**
  1. Trên Cloudflare Dashboard của `mindclock.online`: dù Bot Fight Mode đã tắt, `/v1/health` vẫn dính `Cf-Mitigated: challenge` (`cType: managed`). Kiểm tra Security -> WAF / Security Rules / Under Attack Mode và thêm rule **Skip** cho `/v1/*` và `/download/*`.
  2. `/robots.txt` đang bật **Cloudflare Managed Content** chặn `GPTBot`, `ClaudeBot`, `CCBot`, ... (liên quan `/ai-visibility-scan`).
  3. Để chạy full AI Visibility Scan (`whywontai.com`), cần API key `wwai_...` hoặc quét trực tiếp tại https://whywontai.com/.
