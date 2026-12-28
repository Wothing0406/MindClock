# Plan — T214

1. Rà `MediaPickerBridgeHandler.kt` (đảm bảo hỗ trợ đủ ảnh + PDF/DOCX/TXT).
2. Thêm tự động trừ giáp ma trận vào `challenge_repository.py` + `challenge_service.py` + `WakeChallengeScreen.tsx` + `apiClient.ts`.
3. Truyền `cellId` trong `CafeGameScreen.tsx` & `exam_matrix_models.dart`, thêm `_matrix_submit_http` + tự trừ giáp trong `cafe_state.gd`.
4. Chạy test pytest (`ios_web_api`), Godot headless, Web PWA build, Flutter analyze + test.
5. Export lại Godot WebGL2 + gzip, chạy `flutter build apk --release`.
6. Deploy `ios-web-api` + `ios-pwa` + Godot WebGL2 + `mindclock-android.apk` lên VPS `100.127.204.9`.
7. Chạy 1 phép thử OCR live trên `selfhost-api-1` (tạo ảnh PNG Toán 12 → gọi OCR → verify → xóa bản ghi thử).
8. Cập nhật `tests.md`/`worklog.md`/`handoff.md`, `check_task_records.py`, commit & push `T214`.
