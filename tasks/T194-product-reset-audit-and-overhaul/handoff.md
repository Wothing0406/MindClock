# Handoff — T194 Product Reset & Full Audit

- **Trạng thái:** `verifying` (đã hoàn tất đại tu gốc & toàn bộ test xanh trên máy local; **chưa deploy VPS** theo đúng yêu cầu dừng deploy của người dùng).
- **Đã đạt:** Backend `pytest` 6/6 passed, Web PWA `TSC=0 BUILD=0 VITEST=0` (12/12 files, 34/34 tests), Flutter `flutter analyze` 0 lỗi, Godot 4.3 `GODOT_HEADLESS_TEST_PASS` + WebGL2 export `43.49 MB` (`web_gzip_mb=16.41`).
- **Điểm tiếp tục:** Chờ người dùng kiểm tra thay đổi / bật lại Cloudflare Skip rule cho `/v1/*` và quyết định có build APK mới + deploy VPS hay không.
- **Cần người dùng thao tác thủ công:**
  1. Trên Cloudflare Dashboard của `mindclock.online`: dù Bot Fight Mode đã tắt, `/v1/health` vẫn dính `Cf-Mitigated: challenge` (`cType: managed`). Kiểm tra Security -> WAF / Security Rules / Under Attack Mode và thêm rule **Skip** cho `/v1/*` và `/download/*`.
  2. `/robots.txt` đang bật **Cloudflare Managed Content** chặn `GPTBot`, `ClaudeBot`, `CCBot`, ... (liên quan `/ai-visibility-scan`).
  3. Để chạy full AI Visibility Scan (`whywontai.com`), cần API key `wwai_...` hoặc quét trực tiếp tại https://whywontai.com/.
