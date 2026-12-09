# T163 — Kết Nối Cloudflare Docs MCP & Gỡ Bỏ Toàn Bộ Nguồn / Tên Miền Cloudflare Cũ (`ieltsoasis.site`) Chuẩn Bị Cho Tên Miền Mới

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Kết nối Cloudflare Developer Docs MCP (`https://docs.mcp.cloudflare.com/mcp`):**
     - Bổ sung `cloudflare-docs` (`Streamable HTTP` tới `https://docs.mcp.cloudflare.com/mcp`) vào `~/.gemini/config/mcp_config.json` để tra cứu trực tiếp toàn bộ tài liệu `developers.cloudflare.com` (Cloudflare Tunnel, DNS, Workers, AI Search, Zero Trust) ngay trong Antigravity mà không vướng giới hạn xác minh chủ sở hữu tên miền khi chạy `wrangler ai-search --type web-crawler --source developers.cloudflare.com`, đồng thời hướng dẫn kết nối Cloudflare Marketplace Plugin chính thức cho tài khoản mới.
  2. **Xóa sạch toàn bộ nguồn Cloudflare cũ `ieltsoasis.site` & Tunnel UUID cũ (`c5d3eeea-...`) trên toàn bộ mã nguồn hoạt động (`app/`, `apps/`, `services/`, `deploy/`, `scripts/`):**
     - Thay toàn bộ hằng số mặc định `https://api.ieltsoasis.site`, `mindclock.ieltsoasis.site`, `ios.ieltsoasis.site`, `web.ieltsoasis.site` trong Flutter (`app.dart`, `personal_api_client.dart`, `app_settings_screen.dart`), Kotlin Android (`FirebaseRemoteConfigBridgeHandler.kt`, `GodotCafePlatformView.kt`, `remote_config_defaults.xml`), FastAPI (`services/api`, `services/ios_web_api`), Docker Compose & script build bằng cấu hình trung lập `https://api.mindclock.app` / biến môi trường `PUBLIC_BASE_URL`, `IOS_WEB_PUBLIC_URL`, `CLOUDFLARED_TUNNEL_TOKEN` và hỗ trợ `*.trycloudflare.com` trên cầu nối HTTP của Godot Android.
     - Gỡ bỏ hoàn toàn cấu hình mount cứng tunnel cũ `c5d3eeea-c197-4d05-8cb8-d893fa9d49b4` khỏi `services/api/docker-compose.yml` và `deploy/selfhost/cloudflared-mindclock.yml`.
- **Nguồn yêu cầu:** Yêu cầu trực tiếp của người dùng ngày `2026-12-09` ("npx wrangler ai-search create docs-search --type web-crawler --source developers.cloudflare.com giúp tôi kết nối mcp này để thuận tiện làm việc để hosting web và app androi xoá nguồn cloudfare cũ https://api.ieltsoasis.site/ tôi chuẩn bị setup lại tên miền mới").
- **Liên quan:** `T160`, `T162`.

## Cổng trước coding

- [x] Đã quét toàn bộ repo bằng `git grep -n "ieltsoasis\.site"` (`37` vị trí trong `app/`, `apps/`, `services/`, `deploy/`, `scripts/`).
- [x] Đã kiểm tra cơ chế MCP của Antigravity (`mcp_config.json` Streamable HTTP) và Cloudflare Marketplace Plugin (`antigravity-plugins-partners/plugin/cloudflare`).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả thực tế, ngày/môi trường.
- [x] Docs chuẩn (`docs/00-start/01-hien-trang.md`) cập nhật & `check_task_records.py` PASS.
- [x] `handoff.md` ghi SHA đã push lên `origin/main`.
