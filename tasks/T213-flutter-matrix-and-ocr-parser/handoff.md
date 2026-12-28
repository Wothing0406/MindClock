# Handoff — T213

- **Trạng thái:** `done`
- **Ngày hoàn tất:** 2026-12-28
- **Tóm tắt thay đổi:**
  - **Backend OCR (`services/api/`):** `extract_matrix_text_from_image()` (`gemini_service.py`) fail-closed (`503 OCR_UNAVAILABLE` khi thiếu key/mock mode), nối vào `POST /v1/matrices/upload` chỉ khi file là ảnh (`JPEG/PNG/WebP`). PDF/DOCX/TXT vẫn xử lý local (0 tốn quota).
  - **Web (`apps/ios-pwa/`):** `ExamMatrixVaultPanel.tsx` mở rộng `accept` chọn ảnh chụp `.jpg,.jpeg,.png,.webp,image/*`.
  - **Flutter Android (`app/lib/`):** thêm `postMultipartFile()` (`personal_api_client.dart`), `apiClient` getter (`RemotePersonalFlowRepository`, `PersonalFlowViewModel`), `exam_matrix_models.dart`, `exam_matrix_vault_screen.dart` (kho Cá nhân/Nhóm, lọc môn, dán/tải file/ảnh, checklist xác nhận, xóa 2 bước, dự đoán, `Mở khóa ca`/`Phá giáp` chấm thật, gửi nhóm), gắn entry ở `MeGuestScreen` & `CommitmentGroupScreen`, và đồng bộ `activeMatrix*` xuống `GodotCafeFullscreenHost`.
- **Kiểm thử (2026-12-28):**
  - `pytest`: `test_t213_matrix_ocr_upload.py` `3/3` + `t185`/`t186`/`t189` `3/3` passed.
  - `flutter analyze`: `No issues found!`; `flutter test test/t213_exam_matrix_vault_test.dart`: `2/2 passed`.
  - Web PWA: `t185ExamMatrixVault.test.tsx` `1/1`, `tsc -b`, `vite build` (`8.17s`).
  - Live VPS `100.127.204.9`: `selfhost-api-1` & `selfhost-ios-pwa-1` `healthy`; `ROOT=200`, `AUTH=200`.
- **Rủi ro / Việc chưa làm:**
  - Chưa chạy test OCR với ảnh thật gọi Gemini live (để bảo vệ quota `GEMINI_API_KEY` của MindClock; đã xác minh bằng unit test mock + fail-closed `503`).
  - Chưa test tay `MethodChannelMediaPickerGateway.pickScheduleFileOrImage()` trên máy Android thật và chưa build lại file APK release.
  - Phần áp dụng Ma trận vào **Báo thức sáng** & **Quán Cafe** đã hoàn thành ngay trước đó ở **`T212`** (`ed11a4c`).
- **Điểm tiếp tục chính xác:** Kiểm thử thực tế trên thiết bị Android (chọn ảnh/PDF thật + tạo/xác nhận ma trận + vào Quán Cafe) và nếu cần thì nối tự động trừ giáp ma trận từ kết quả Báo thức/Cafe.
