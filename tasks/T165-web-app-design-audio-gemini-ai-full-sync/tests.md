# Kiểm thử — T165

| Mã TC | Đối chiếu AC | Lệnh / Bước kiểm tra | Kết quả mong đợi | Kết quả thực tế |
| --- | --- | --- | --- | --- |
| TC1 | AC1 | `.\services\api\.venv\Scripts\python.exe -m pytest services\ios_web_api\tests -q` & unit test `apiClient` dual-envelope | Đăng nhập/refresh đồng bộ PostgreSQL, gọi `/v1/*` từ Web không bị lỗi giả `"Chưa thực hiện được thao tác này"` | **PASS** (`4 passed in 6.03s`, `2026-12-09`) |
| TC2 | AC2, AC3 | `npm test -- --run` & `npm run build` trong `apps/ios-pwa` (kiểm tra Logo `MindClockBrandMark`, Dark Mode, Audio Bus decibel mapping `slider^2`, Luyện đề & Trợ giảng, `0` từ kỹ thuật cấm) | Toàn bộ test PASS, bundle build sạch lỗi TypeScript | **PASS** (`7 passed (7)`, `tsc -b && vite build` `✓ built in 4.45s`, `0` từ kỹ thuật cấm, `2026-12-09`) |
| TC3 | AC1, AC3 | `flutter analyze --no-pub`, `flutter test`, build Release APK, `check_hosting_readiness.py` & deploy live lên VPS `100.127.204.9` | `0` lỗi analyze, test PASS, 6/6 container VPS healthy & live HTTPS `200 OK` | **PASS** (`No issues found!`, `4/4` Flutter tests passed, `mindclock-android.apk` `90,873,226` bytes, `HOSTING_READINESS_OK`, 6/6 container VPS healthy, `sw.js` `v8` + `icon-192.svg` `MindClockBrandMark` + `/api/v1/health` + `/v1/health` + `/download/mindclock-android.apk` `200 OK`, `2026-12-09`) |
