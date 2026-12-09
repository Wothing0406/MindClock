# Bàn giao nhiệm vụ — T163

- **Trạng thái cuối:** `done`
- **Các thay đổi chính:**
  1. **Kết nối Cloudflare Docs AI Search MCP (`C:\Users\QuangDev\.gemini\config\mcp_config.json`):** Khai báo `"cloudflare-docs": { "url": "https://docs.mcp.cloudflare.com/mcp" }` (endpoint `docs-ai-search` chính chủ của Cloudflare lập chỉ mục toàn bộ `developers.cloudflare.com`), xác nhận JSON-RPC `initialize` trả `200 OK`.
  2. **Gỡ sạch 100% tên miền & tunnel Cloudflare cũ (`app/`, `apps/`, `services/`, `deploy/`, `scripts/`):**
     - Xóa toàn bộ `https://api.ieltsoasis.site`, `mindclock.ieltsoasis.site`, `ios.ieltsoasis.site`, `web.ieltsoasis.site` và UUID tunnel cũ `c5d3eeea-c197-4d05-8cb8-d893fa9d49b4` (`git grep` = `0` kết quả).
     - `MindClockApp._initializeAll()` tự nhận `apiBaseUrl` từ Firebase Remote Config; `GodotCafePlatformView.kt` mở cho `*.trycloudflare.com` và host cấu hình động; `docker-compose.yml` & `cloudflared-mindclock.yml` chuyển sang `CLOUDFLARED_TUNNEL_TOKEN` cho tên miền mới.
- **Bằng chứng kiểm thử (`2026-12-09`, Windows 11):**
  - `flutter analyze --no-pub`: `No issues found!` · `flutter test`: PASS.
  - `pytest services/ios_web_api/tests -q`: `4 passed` · `vitest run`: `5 passed` · `check_hosting_readiness.py`: `HOSTING_READINESS_OK`.
- **Rủi ro / Lưu ý khi có tên miền mới:** Khi trỏ xong tên miền mới (VD: `https://mindclock.tenmienmoi.vn`), chỉ cần điền vào `deploy/selfhost/.env` (`PUBLIC_BASE_URL` & `IOS_WEB_PUBLIC_URL`), cập nhật `api_base_url` trên Firebase Remote Config hoặc build APK bằng `.\scripts\build_release_apk.ps1 -ApiBaseUrl "https://mindclock.tenmienmoi.vn"`.
- **Git / GitHub sync:** Đã push lên nhánh `origin/main` tại commit `82570d1` (`chore(T163): purge legacy ieltsoasis.site domain & tunnel config and wire RemoteConfig API base URL`).
- **Điểm tiếp tục chính xác:** Thiết lập tên miền mới trên Cloudflare và điền `CLOUDFLARED_TUNNEL_TOKEN` vào `deploy/selfhost/.env`.
