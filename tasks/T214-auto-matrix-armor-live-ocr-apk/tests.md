# Tests — T214

| AC | TC | Lệnh / Cách kiểm | Kết quả |
| --- | --- | --- | --- |
| AC-1 | TC-1: `submit_challenge` / `record_completed_challenge_atomic` trừ giáp `12` trên ô ma trận khớp môn (từ `25` → `13`) | `services/api/.venv/Scripts/python.exe -m pytest tests/test_t212_matrix_alarm_priority.py -v` | **PASS** (`1 passed`) |
| AC-2 | TC-2: Godot headless `active_matrix_cell_ids` & `build_matrix_checkpoint_submit_payload` + export WebGL2 + gzip | `Godot_v4.3 --headless --script res://tests/test_t212_active_matrix.gd` + export + `gzip_godot_web.py` | **PASS** (`T212_ACTIVE_MATRIX_PASS`, `EXPORT_EXIT=0`, `index.pck.gz` `11,336,069` B) |
| AC-3 | TC-3: Live Gemini Vision OCR trên ảnh PNG Toán 12 trong `selfhost-api-1` | SSH live call `GeminiService.extract_matrix_text_from_image` + `verify_matrix_subject_alignment` + `extract_matrix_cells_from_text` | **PASS** (`OCR_LEN=337`, `ALIGN_SCORE=100`, `LOCKED_HITS=10`, `5` chủ đề, đã xóa ảnh tạm) |
| AC-4 | TC-4: Bổ sung `.docx`/`.doc` ở `MediaPickerBridgeHandler.kt`, dọn cache cũ & `flutter build apk --release` | `flutter build apk --release` (`286.2s`) | **PASS** (`92,535,742` B / `88.2MB`, `APK_EXIT=0`) |
| AC-5 | TC-5: Deploy VPS (`ios-web-api`, `ios-pwa`, Godot WebGL2, APK) & verify `HTTP 200` + `check_task_records.py` | SSH `100.127.204.9` `127.0.0.1:18088` | **PASS** (`ROOT=200`, `CAFE_PCK=200`, `/download/mindclock-android.apk` `92,535,742` B) |
