# Worklog — T213

- 2026-12-28: Khảo sát xong `matrix_ingestion_service.py`, `gemini_service.py` (`_generate_with_fast_fallback(prefer_vision=True)`), `personal_api_client.dart`, `method_channel_media_picker_gateway.dart` (`pickScheduleFileOrImage()`), `godot_cafe_fullscreen_host.dart`.
- 2026-12-28: Thêm `extract_matrix_text_from_image()` (`gemini_service.py`), `is_image_upload()` & `resolve_image_mime_type()` (`matrix_ingestion_service.py`), nối vào `POST /v1/matrices/upload` (`routes/v1.py`), cập nhật `accept` ảnh ở `ExamMatrixVaultPanel.tsx`.
- 2026-12-28: Tạo `exam_matrix_models.dart`, `exam_matrix_vault_screen.dart`, thêm `postMultipartFile()` vào `personal_api_client.dart`, expose `apiClient` trên `RemotePersonalFlowRepository`/`PersonalFlowViewModel`, gắn nút mở tại `MeGuestScreen` & `CommitmentGroupScreen`, đẩy `activeMatrix*` xuống `GodotCafeFullscreenHost`.
- 2026-12-28: Sửa tên auth fixture trong `test_t213_matrix_ocr_upload.py` (`app_env='test'`, `Bearer dev:...`) và các getter `MindClockTheme` (`paper`/`error`/`outline`) + `MathFormulaText` positional arg trong Flutter; tất cả check đều pass.
- 2026-12-28: Deploy `api` + `ios-pwa` lên VPS `100.127.204.9`, cả 2 container `healthy`, `ROOT=200`, `AUTH=200`.
