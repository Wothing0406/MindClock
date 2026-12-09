# Đặc tả nhiệm vụ — T163

## Tiêu chí nghiệm thu (Acceptance Criteria)

- **AC1 (Kết nối Cloudflare Docs MCP sẵn sàng):** `~/.gemini/config/mcp_config.json` có cấu hình `cloudflare-docs` trỏ tới `https://docs.mcp.cloudflare.com/mcp` (chuẩn Streamable HTTP của Antigravity) và endpoint phản hồi hợp lệ.
- **AC2 (Xóa 100% tham chiếu `ieltsoasis.site` & tunnel cũ trong mã nguồn chạy thật):** `git grep "ieltsoasis\.site" -- app apps services deploy scripts game_godot` và `git grep "c5d3eeea" -- app apps services deploy scripts` đều trả về **`0` kết quả**.
- **AC3 (App Android & Web PWA sẵn sàng nhận tên miền mới linh hoạt):** App Android hỗ trợ truyền `--dart-define=MINDCLOCK_API_BASE_URL=https://<ten-mien-moi>`, tự nạp `api_base_url` từ Firebase Remote Config hoặc đổi trực tiếp trong Cài đặt ứng dụng (cầu nối Godot Android chấp nhận host cấu hình động & `*.trycloudflare.com`); Docker Compose dùng `CLOUDFLARED_TUNNEL_TOKEN` cho tên miền mới.
- **AC4 (Toàn bộ test không hồi quy):** `flutter analyze --no-pub`, `flutter test`, `pytest`, `vitest` và `check_hosting_readiness.py` đều PASS.
