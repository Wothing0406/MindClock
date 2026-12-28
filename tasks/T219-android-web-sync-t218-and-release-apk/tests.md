# Tests — T219

| AC | Test Case | Kết quả |
|---|---|---|
| AC-1..4 | `flutter analyze --no-pub` (`No issues found!`) + `flutter test` (`t219`, `t213`, `t092` — `7/7` passed) | PASS (2026-12-28) |
| AC-5 Web | `npx tsc -b`, `npx vitest run` (`16/16` file, `46/46` test), `npm run build` (`4.69s`) | PASS (2026-12-28) |
| AC-5 API | `services/api` `test_t191` (`1/1`) + `services/ios_web_api` (`13/13`) | PASS (2026-12-28) |
| AC-5 APK | `flutter build apk --release` → `app-release.apk` (`88.2MB` / `92,535,742` B, `0.3.2+5`) | PASS (2026-12-28) |
| Live VPS | `api`, `ios-web-api`, `ios-pwa` `healthy`; `/`, `/health`, `/api/v1/app-version`, `/download/mindclock-android.apk` `HTTP 200` | PASS (2026-12-28) |
