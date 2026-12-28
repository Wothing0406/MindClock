# Bàn giao nhiệm vụ — T208

- **Trạng thái cuối:** `done`
- **Thay đổi:** `deploy/selfhost/docker-compose.selfhost.yml`, `services/api/app/services/vnhsge_corpus_analyzer.py`, `services/api/tests/test_f4_u3_u1_upgrade.py`, `services/api/tests/test_u2_f3_upgrade.py`, `tasks/T208-branch-cleanup-backup-and-final-fixes/*`.
- **Test đã chạy (2026-12-28):** API `pytest` `38/38 passed`; `test_local_cafe_preview.py` `6/6 OK`; Godot `GODOT_HEADLESS_TEST_PASS`; Web PWA `vitest` `13/13 (38/38)` + `tsc -b` + `vite build` (`4.05s`); Flutter `analyze` clean; VPS live `health` OK + backup `400,049` B `GZIP_OK`.
- **Rủi ro / Chưa kiểm:** chưa mở trình duyệt thật vượt Cloudflare challenge để kiểm trực quan WebGL2, chưa rebuild/cài APK trên Android thật, chưa gọi live Gemini API (bảo vệ quota).
- **Git:** commit & push `T208` lên `main`; xóa 2 nhánh phụ `Long` và `long` trên GitHub để loại bỏ hoàn toàn xung đột hoa/thường trên Windows.
