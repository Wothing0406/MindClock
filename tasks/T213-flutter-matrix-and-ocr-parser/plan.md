# Plan — T213

1. Thêm `extract_matrix_text_from_image()` trong `services/api/app/services/gemini_service.py` (fail-closed khi thiếu key/mock).
2. Thêm `is_image_upload()` trong `matrix_ingestion_service.py` và nối nhánh ảnh vào `POST /v1/matrices/upload` trong `services/api/app/routes/v1.py`.
3. Cập nhật `accept` file input trong `apps/ios-pwa/src/components/ExamMatrixVaultPanel.tsx`.
4. Thêm `postMultipartFile()` trong `app/lib/data/services/personal_api_client.dart`, expose `apiClient` trên `RemotePersonalFlowRepository` và `PersonalFlowViewModel`.
5. Tạo `app/lib/domain/models/exam_matrix_models.dart` & `app/lib/ui/features/community/views/exam_matrix_vault_screen.dart`.
6. Gắn entry point ở `MeGuestScreen` và `CommitmentGroupScreen`, và đồng bộ `activeMatrix*` vào `GodotCafeFullscreenHost`.
7. Viết test `services/api/tests/test_t213_matrix_ocr_upload.py` (mock OCR) & `app/test/t213_exam_matrix_vault_test.dart`.
8. Chạy `pytest`, `flutter analyze`, `flutter test`, Web build, deploy `api` + `ios-pwa` lên VPS, kiểm chứng, commit & push `T213`.
