# Kế hoạch thực hiện — T163

- [x] Khởi tạo hồ sơ `tasks/T163-connect-cloudflare-docs-mcp-and-purge-legacy-ieltsoasis-domain/`.
- [x] Đăng ký `cloudflare-docs` (`https://docs.mcp.cloudflare.com/mcp`) vào `C:\Users\QuangDev\.gemini\config\mcp_config.json` và xác nhận handshake `200 OK` (`docs-ai-search v0.5.0`).
- [x] Xóa sạch toàn bộ `ieltsoasis.site` và tunnel UUID cũ trong `app/`, `apps/`, `services/`, `deploy/`, `scripts/` + nối đọc tự động `api_base_url` từ Firebase Remote Config trong `app/lib/app.dart`.
- [x] Chạy `git grep` xác nhận `0` kết quả tồn đọng, chạy `flutter analyze` (`No issues found!`), `flutter test` (`PASS`), `pytest` (`4/4 PASS`), `vitest` (`5/5 PASS`) và `check_hosting_readiness.py` (`HOSTING_READINESS_OK`).
- [x] Cập nhật `docs/00-start/01-hien-trang.md`, `check_task_records.py` và push lên `origin/main`.
