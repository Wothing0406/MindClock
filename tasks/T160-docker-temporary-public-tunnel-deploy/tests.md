# Kiểm thử — T160

- **Ngày & Môi trường:** `2026-12-08`, Windows 11, Docker Desktop (`api-postgres-1`, `api-redis-1`, `api-api-1`, `api-ios-web-api-1`, `api-ios-pwa-1`, `api-temp-tunnel-1`).

| Mã TC | Đối chiếu AC | Lệnh / Bước kiểm tra | Kết quả mong đợi | Kết quả thực tế |
| --- | --- | --- | --- | --- |
| TC1 | AC3 | `PYTHONPATH=services/ios_web_api python -m pytest services/ios_web_api/tests -q` | Unit/API test cho dynamic origin & CORS trên `*.trycloudflare.com` PASS | **PASS** (`4 passed in 8.22s`) |
| TC2 | AC1, AC2, AC4 | `python scripts/get_temp_docker_url.py --verify` | Lấy được URL `https://*.trycloudflare.com` từ Docker và xác nhận `/`, `/sw.js`, `/godot-cafe/index.html`, `/api/v1/health`, `/download/mindclock-android.apk` trả `200 OK` | **PASS** (`TEMP_DOCKER_URL=https://corpus-suddenly-cons-patrol.trycloudflare.com`, `5/5` endpoint trả `200`) |
| TC3 | AC2, AC3 | Kiểm tra `X-Forwarded-Host` & CORS `Origin: https://*.trycloudflare.com` trên `/api/v1/hub` | Trả đúng origin link tạm cho `automationWakeUrl` & `wakeChallengeUrl` | **PASS** |
