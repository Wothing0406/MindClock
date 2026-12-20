# Tests — T194 Product Reset & Full Audit

| AC | TC | Lệnh / Kết quả thực tế |
|---|---|---|
| AC5 (Backend) | pytest T185–T191 | `6 passed, 1 warning in 53.18s` (2026-12-19) |
| AC1–AC5 (Web PWA) | `tsc -b && vite build && vitest run` | `TSC=0 BUILD=0 VITEST=0` — 12/12 files, 34/34 tests passed (2026-12-19) |
| AC5 (Flutter) | `flutter analyze` & `flutter test test/t184_ai_quota_backup_test.dart` | `No issues found! (ran in 44.8s)` & `All tests passed! (2/2)` (2026-12-19) |
| AC4 (Godot 4.3) | `scripts/build_godot_cafe.py` | `GODOT_HEADLESS_TEST_PASS` & `GODOT_WEB_EXPORT_READY total_mb=43.49 web_gzip_mb=16.41` (2026-12-19) |
| AC5 (Android APK `0.3.0+3`) | `gradlew assembleRelease` (`%TEMP%\mc_t194_apk_*`) | `BUILD SUCCESSFUL in 6m 23s`, `dist/apk/mindclock-android.apk` (`91,470,238` bytes, 2026-12-20) |
| Repo Hygiene | `check_task_records.py` & `check_docs_links.py` | `Task records OK`; 0 link gãy trong `docs/` và `tasks/` (18 warning đều nằm ở file tham chiếu `.agents/skills/*`) |
| Live Gemini Probe | Python `httpx` probe tới `v1beta/models/*` | `gemini-3.5-flash-lite` HTTP 200 OK, `gemini-flash-lite-latest` HTTP 200 OK, `gemini-3-flash-preview` HTTP 200 (bị cắt khi maxOutputTokens=64 do thinking), `gemini-flash-latest` ReadTimeout, `gemini-2.5-*` HTTP 404 |
| Live Domain Probe | `mindclock.online/v1/health` & `/robots.txt` | `/v1/health` vẫn HTTP 403 (`Cf-Mitigated: challenge`, `cType: managed`); `/robots.txt` đang là Cloudflare Managed chặn `GPTBot`/`ClaudeBot`/`CCBot` |
