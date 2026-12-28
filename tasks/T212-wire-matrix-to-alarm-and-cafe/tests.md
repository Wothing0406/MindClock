# Tests — T212

| AC | TC | Lệnh / Cách kiểm | Kết quả |
| --- | --- | --- | --- |
| AC-1, AC-2 | TC-1: `get_wake_challenge` ưu tiên đúng câu theo ô ma trận còn giáp (cá nhân & nhóm), cô lập user lạ, fallback khi không có ma trận | `services/api/.venv/Scripts/python.exe -m pytest tests/test_t212_matrix_alarm_priority.py -v` (2026-12-28, Windows) | **PASS** (`1 passed`) |
| AC-2 | TC-2: Không hồi quy suite `ios_web_api` hiện có | `services/api/.venv/Scripts/python.exe -m pytest tests/test_t153* tests/test_t155* tests/test_t166* tests/test_t168* tests/test_t180* -v` | **PASS** (`8 passed`) |
| AC-3, AC-4 | TC-3: Typecheck, unit tests & build Web PWA | `cd apps/ios-pwa; npx tsc -b; npx vitest run; npm run build` | **PASS** (`built in 3.88s`) |
| AC-5 | TC-4: Godot headless kiểm logic `active_matrix_*` & xuất WebGL2 + gzip | `Godot_v4.3 --headless --path game_godot res://tests/test_runner.tscn` + `test_t212_active_matrix.gd` + `--export-release "Web"` + `gzip_godot_web.py` | **PASS** (`GODOT_HEADLESS_TEST_PASS`, `T212_ACTIVE_MATRIX_PASS`, `EXPORT_EXIT=0`, `index.pck.gz` `11,334,649` B) |
| AC-6 | TC-5: Deploy VPS & smoke test nội bộ `HTTP 200` + `check_task_records.py` | SSH `100.127.204.9` `127.0.0.1:18088` + `py scripts/check_task_records.py` | **PASS** (`ROOT=200`, `CAFE_HTML=200`, `CAFE_PCK_GZ=200`, `AUTH_PROVIDERS=200`, `WAKE_NOAUTH=401`, `Task records OK`) |
