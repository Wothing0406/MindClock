# Handoff — T214

- **Trạng thái:** `done`
- **Ngày hoàn tất:** 2026-12-28
- **Tóm tắt thay đổi:**
  - **Tự động trừ giáp ma trận:**
    - Báo thức sáng (`services/ios_web_api/app/repositories/challenge_repository.py` + `challenge_service.py`): khi hoàn thành đúng báo thức sáng, tự động cập nhật `attempts_count += 1`, `correct_count += 1`, `armor_remaining = max(0, armor_remaining - 12)` trên ô khớp `topic_id` (hoặc ô còn giáp đầu tiên) của ma trận `active` cùng môn trong cùng transaction; trả thêm `matrixArmorUpdated` + thông báo ngắn trong `messageVi`.
    - Quán Cafe (`game_godot/scripts/cafe_state.gd`, `CafeGameScreen.tsx`, `exam_matrix_models.dart`): truyền `cellId` kèm `activeMatrixTopics`, tự gọi `POST /v1/matrices/{id}/checkpoint-submit` trong `_emit_learning_attempt()` khi online & đúng môn (offline-safe).
  - **Sửa Android picker (`MediaPickerBridgeHandler.kt`):** bổ sung MIME type `.docx` & `.doc` còn thiếu trong `pickScheduleFile`.
  - **Live Gemini Vision OCR (1 request):** chạy ảnh PNG đề cương Toán 12 thật trên `selfhost-api-1` (`gemini-3-flash-preview`), trích xuất `337` ký tự tiếng Việt chuẩn, `ALIGN_SCORE=100`, `LOCKED_HITS=10`, bóc đúng `5` chủ đề (`khao_sat_ham_so`, `vecto_khong_gian_oxyz`, `mau_so_lieu_ghep_nhom`, `nguyen_ham_tich_phan`, `phuong_trinh_mp_dt_mc_oxyz`), đã xóa ảnh tạm.
  - **Build & Deploy APK + Server:** `flutter build apk --release` pass (`92,535,742` B / `88.2MB`), upload atomic lên VPS `/home/quang/MindClock/dist/apk/mindclock-android.apk` (`/download/mindclock-android.apk` HTTP `200`, `application/vnd.android.package-archive`, `Content-Length: 92535742`). Rebuild & restart `ios-web-api` + `ios-pwa` + Godot WebGL2 bundle (`index.pck.gz` `11,336,069` B).
- **Kiểm thử (2026-12-28):**
  - `pytest services/ios_web_api/tests/test_t212_matrix_alarm_priority.py`: `1/1 passed` (gồm auto-armor `25` → `13`).
  - Godot headless `test_t212_active_matrix.gd`: `T212_ACTIVE_MATRIX_PASS` + WebGL2 export `EXPORT_EXIT=0`.
  - Web PWA: `tsc -b` + `vite build` (`2.89s`).
  - Live VPS `100.127.204.9`: `selfhost-api-1`, `selfhost-ios-web-api-1`, `selfhost-ios-pwa-1` đều `healthy`; `ROOT=200`, `CAFE_PCK=200`, `/download/mindclock-android.apk` `200`.
- **Rủi ro / Việc chưa làm:**
  - Chưa test bấm tay `pickScheduleFileOrImage()` trên điện thoại Android vật lý vì `adb devices` hiện trống (chưa cắm máy).
  - Test OCR live mới kiểm trên 1 ảnh chữ máy in sắc nét (`t214_ocr_sample.png`), chưa thử ảnh chụp tay nghiêng/mờ bằng camera điện thoại thật.
- **Điểm tiếp tục chính xác:** Tải & cài `https://mindclock.online/download/mindclock-android.apk` lên điện thoại Android thật để kiểm thử chọn ảnh/file `.docx`/`.pdf` và chuông báo thức trừ giáp thực tế.
