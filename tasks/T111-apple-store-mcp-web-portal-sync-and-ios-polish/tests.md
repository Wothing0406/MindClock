# Kế hoạch và kết quả kiểm thử T111

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | `hig_checker.py batch` cho bảng màu + target sau sửa (`nightError` `#FF7A88` trên `#101A30`, `chipTheme` padded) | `score >= 90`, `nightError` >= 4.5:1 (`6.92:1`), `0` vi phạm | Python 3 trên Windows (`2026-12-04`) | **100 / 100 (`0 violations`)**; `flutter analyze --no-pub`: **0 issues** (`2026-12-04`) |
| TC-02 | AC-02 | Unit test `resolveApiBaseUriFor` + toàn bộ `flutter test --no-pub -j 1` | Release mặc định `https://api.ieltsoasis.site`; debug giữ `127.0.0.1` / `10.0.2.2`; không vỡ test cũ | Windows · Flutter `3.50.0` (`2026-12-04`) | **248/248 PASS** (`06:10 +248: All tests passed!`) |
| TC-03 | AC-03 | `pytest` kiểm `GET` & `HEAD` cho `/`, `/play`, `/download`, `/web/assets/*`, `/cafe-assets/*`, `/cafe-audio/*`, chặn traversal, đóng `/demo` & `/product` khi `production` | Đủ route `200`/`307`, traversal trả `404`, `/demo` & `/product` trả `404` | `services/api/.venv/Scripts/python.exe -m pytest` (`2026-12-04`) | **30 passed** (`test_t109_web_portal_and_auth_sync.py`, `test_t088_release_gates.py`, `test_auth_jwt.py`, `test_api_v1.py`, `test_product_mobile.py`) |
| TC-04 | AC-04 | Register → `/v1/auth/refresh` → `GET /v1/me` + `POST /v1/study/sessions` + `/finish` → `GET /v1/progress/summary` | Phiên học ghi PostgreSQL & XP/hồ sơ đọc đồng nhất | `pytest` + Live HTTPS E2E (`2026-12-04`) | **PASS** (đã chạy cả TestClient SQLite & PostgreSQL thật) |
| TC-05 | AC-05 | Rebuild `api-api-1` (`docker compose up -d --build api`) + kiểm HTTPS qua `https://api.ieltsoasis.site` (`verify_live_domain.py`) | Health `dbReady=true`, `GET`/`HEAD` `200 OK` cho `/`, `/download`, `/web/assets/*`, `/cafe-assets/*`, `/cafe-audio/*`, `/download/mindclock-android.apk` (`70,540,821B`), roundtrip auth/me/sessions/rooms & cleanup `DELETE /v1/me` `202` | Windows + Docker Desktop + Cloudflare Tunnel (`2026-12-04`) | **PASS** (`xp=1`, user test đã cleanup & xác minh không còn orphan) |

## Cổng theo rủi ro

- **iOS Xcode & Thiết bị thật (`chưa chạy trên Windows`):** Chưa chạy `xcodebuild` / TestFlight `.ipa` hay test VoiceOver / Dynamic Island / Time-Sensitive notification trên iPhone thật vì máy host là Windows không có macOS/Xcode hoặc khóa `.p8` Apple Developer của user (`ios-testflight.yml` sẵn sàng chạy trên `macos-latest` khi nạp đủ 6 secrets).
- **Docs & Task Records (`2026-12-04`):** `python scripts/check_docs_links.py` → **PASS local links in 916 Markdown files**; `python scripts/check_task_records.py` → **Task records OK**.
