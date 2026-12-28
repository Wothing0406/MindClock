# Tests — T213

| AC | TC | Lệnh / Cách kiểm | Kết quả |
| --- | --- | --- | --- |
| AC-1 | TC-1: Upload ảnh đề cương gọi Gemini OCR (mock), kiểm môn, chặn fail-closed khi thiếu key, không gọi Gemini cho TXT/PDF | `services/api/.venv/Scripts/python.exe -m pytest tests/test_t213_matrix_ocr_upload.py -v` + `test_t185`/`t186`/`t189` | **PASS** (`3/3` + `3/3`) |
| AC-2, AC-3 | TC-2: `flutter analyze` sạch & widget test màn `ExamMatrixVaultScreen` pass | `cd app; flutter analyze; flutter test test/t213_exam_matrix_vault_test.dart` | **PASS** (`No issues found!`, `2/2 passed`) |
| AC-4 | TC-3: Web PWA typecheck, test & build pass | `cd apps/ios-pwa; npx tsc -b; npx vitest run src/__tests__/t185ExamMatrixVault.test.tsx; npm run build` | **PASS** (`1/1`, `built in 8.17s`) |
| AC-5 | TC-4: Deploy `api` + `ios-pwa` lên VPS & smoke check `HTTP 200` + `check_task_records.py` | SSH `100.127.204.9` `127.0.0.1:18088` + `py scripts/check_task_records.py` | **PASS** (`api`/`ios-pwa` healthy, `ROOT=200`, `AUTH=200`, `Task records OK`) |
