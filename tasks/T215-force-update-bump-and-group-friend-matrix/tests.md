# Tests — T215

| AC | TC | Lệnh / Cách kiểm | Kết quả |
| --- | --- | --- | --- |
| AC-1 | TC-1: `test_t191` & `t173` pass với `2026.12.28-t215`, `mindclock-ios-shell-v20`, `androidVersionCode=4` | `pytest test_t191*` + `vitest t173*` | **PASS** (`1/1` + `4/4`) |
| AC-2, AC-3 | TC-2: Web PWA `tsc -b`, `vitest` (`t185`, `t173`, `iosPwa`), `vite build` & Flutter `analyze`, `test` | CLI | **PASS** (`9/9`, `built in 4.11s`, `No issues found!`, `2/2`) |
| AC-4 | TC-3: Build APK `0.3.1+4`, deploy VPS (`api`, `ios-web-api`, `ios-pwa`, APK), verify `/api/v1/app-version`, `/v1/app-version`, `/sw.js`, `/download/mindclock-android.apk` | SSH `127.0.0.1:18088` | **PASS** (`2026.12.28-t215`, `androidVersionCode=4`, APK `92,535,742` B `HTTP 200`, `sw.js` `HTTP 200`) |
| AC-5 | TC-4: `check_task_records.py`, commit & push `T215` | Git + Python checker | pending |
