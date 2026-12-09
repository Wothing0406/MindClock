# Kiểm thử — T163

- **Ngày & Môi trường:** `2026-12-09`, Windows 11, Flutter Stable, Python 3.11/3.13, Vitest 2.1.9.

| Mã TC | Đối chiếu AC | Lệnh / Bước kiểm tra | Kết quả mong đợi | Kết quả thực tế |
| --- | --- | --- | --- | --- |
| TC1 | AC1 | Kiểm tra JSON `~/.gemini/config/mcp_config.json` & MCP `initialize` tới `https://docs.mcp.cloudflare.com/mcp` | JSON hợp lệ, MCP trả `200 OK` | **PASS** (`MCP_STATUS= 200`, `serverInfo: docs-ai-search 0.5.0`) |
| TC2 | AC2 | `git grep "ieltsoasis\.site" -- app apps services deploy scripts game_godot` & `git grep "c5d3eeea" -- app apps services deploy scripts game_godot` | `0` kết quả còn sót | **PASS** (`exit code 1`, `0` dòng khớp) |
| TC3 | AC3, AC4 | `flutter analyze --no-pub`, `flutter test`, `pytest services/ios_web_api/tests`, `vitest run`, `check_hosting_readiness.py` | Toàn bộ PASS `0` lỗi | **PASS** (`No issues found!`, Flutter `6/6` PASS, Pytest `4/4` PASS, Vitest `5/5` PASS, `HOSTING_READINESS_OK`) |
