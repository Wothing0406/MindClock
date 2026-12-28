# Worklog — T214

- 2026-12-28: Xác nhận `selfhost-api-1` có `has_gemini_key=True`, `gemini_mock_mode=False`, model `gemini-3-flash-preview`. `adb devices` trống (chưa cắm máy Android thật).
- 2026-12-28: Rà `MediaPickerBridgeHandler.kt`, phát hiện và sửa thiếu MIME type `.docx` (`application/vnd.openxmlformats-officedocument.wordprocessingml.document`) & `.doc` (`application/msword`) trong `pickScheduleFile`.
- 2026-12-28: Thêm tự động trừ giáp ma trận (`12` giáp/câu đúng) trong `challenge_repository.py` + `challenge_service.py` (Báo thức sáng) và `_post_matrix_armor_hit()` trong `cafe_state.gd` (Quán Cafe, truyền `cellId` từ `CafeGameScreen.tsx` & `exam_matrix_models.dart`).
- 2026-12-28: Chạy live OCR 1 ảnh đề cương Toán 12 trên `selfhost-api-1` → pass ngay lần đầu (`OCR_LEN=337`, `ALIGN_SCORE=100`, `5` chủ đề khớp). Đã dọn ảnh tạm `/tmp/t214_ocr_sample.png`.
- 2026-12-28: Lần edit đầu ở `cafe_state.gd` khớp nhầm 44 chỗ `state_updated.emit()` → `git checkout -- game_godot/scripts/cafe_state.gd` khôi phục sạch `ed11a4c` và áp lại đúng 4 target duy nhất.
- 2026-12-28: Build APK release 2 lần đầu lỗi lock cache cũ (`flutter_tools\gradle\build` và `app\build\jni\...`) → dọn sạch cache + `--no-daemon`/`in-process` → `flutter build apk --release` pass (`92,535,742` B), upload atomic lên VPS `/home/quang/MindClock/dist/apk/mindclock-android.apk`.
- 2026-12-28: Rebuild & restart `ios-web-api` + `ios-pwa` + Godot WebGL2 bundle (`index.pck.gz` `11,336,069` B) trên VPS.
