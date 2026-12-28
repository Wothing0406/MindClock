# Spec — T213: Flutter Exam Matrix Vault & Gemini OCR Upload

## Phân tích & Mở rộng
1. **Luồng dữ liệu thật:**
   - **OCR ảnh (`POST /v1/matrices/upload`):** Client gửi `multipart/form-data` (`subjectCode`, `gradeLevel`, `titleVi`, `examDate?`, `file`). Nếu là ảnh (`image/*` hoặc `.jpg/.jpeg/.png/.webp`), backend gọi `GeminiService.extract_matrix_text_from_image(...)` để bóc chữ trung thực → đưa qua `create_draft_matrix(...)` (4 cổng chống bypass lệch môn + `<untrusted_upload>` + chờ học sinh xác nhận). PDF/DOCX/TXT vẫn đọc local bằng `pypdf`/zipfile.
   - **Flutter `ExamMatrixVaultScreen`:** Đọc/ghi qua `PersonalApiClient` (`GET /matrices/vault`, `POST /matrices/parse`, `POST /matrices/upload`, `POST /matrices/{id}/confirm`, `POST /matrices/{id}/share-to-group`, `GET /matrices/{id}/forecast`, `POST /matrices/{id}/checkpoint-question`, `POST /matrices/{id}/checkpoint-submit`, `DELETE /matrices/{id}`).
   - **Godot Bridge Flutter:** `GodotCafeFullscreenHost` tải nhẹ `/matrices/vault?scope=personal` (fallback `group`) khi có `authToken` và đính `activeMatrixId/Title/Subject/Topics` vào `_buildHostStatePayload()`.
2. **4 trạng thái UI:**
   - (a) Đang tải: `CircularProgressIndicator` gọn trong card/màn.
   - (b) Chưa có dữ liệu / chưa đăng nhập: hướng dẫn ngắn gọn tải/dán đề cương (hoặc nhắc đăng nhập để đồng bộ kho).
   - (c) Lỗi / mất mạng / OCR bị khóa / lệch môn: hiện thông báo tiếng Việt đời thường, nút thử lại hoặc hướng dẫn dán văn bản.
   - (d) Tên ma trận dài / bấm liên tục: `TextOverflow.ellipsis`, khóa nút (`_busy`) khi đang gửi/chấm/xóa.
3. **Điểm mù / Rủi ro:**
   - Ảnh quá 5 MB hoặc định dạng lạ → chặn sớm ở cả client và backend (`413`/`415`).
   - Prompt injection bên trong ảnh đề cương → chỉ yêu cầu Gemini chép chữ thô, sau đó đi qua `sanitize_untrusted_text` + `verify_matrix_subject_alignment`.
   - Test backend tuyệt đối mock Gemini (0 tốn quota `GEMINI_API_KEY` của MindClock).

## Acceptance Criteria
- **AC-1:** `POST /v1/matrices/upload` nhận ảnh `JPEG/PNG/WebP` → gọi `extract_matrix_text_from_image` → tạo draft matrix qua đủ cổng kiểm môn; fail-closed `503 OCR_UNAVAILABLE` khi thiếu key/mock mode. PDF/DOCX/TXT vẫn không gọi Gemini.
- **AC-2:** `ExamMatrixVaultScreen` trên Flutter hỗ trợ kho Cá nhân/Nhóm, lọc môn, dán/tải file/ảnh, checklist xác nhận, xóa 2 bước, xem dự đoán, làm bài `Ôn nhanh`/`Phá giáp` chấm thật, và mở từ `MeGuestScreen` + `CommitmentGroupScreen`.
- **AC-3:** `GodotCafeFullscreenHost` truyền `activeMatrix*` xuống Godot Cafe khi user có ma trận `active`.
- **AC-4:** `ExamMatrixVaultPanel.tsx` trên Web chấp nhận chọn ảnh `.jpg,.jpeg,.png,.webp,image/*`.
- **AC-5:** Pass `pytest` (mock OCR), `flutter analyze` + `flutter test` widget test mới, Web `tsc -b` + `vitest` + `vite build`, `check_task_records.py`, deploy `api` + `ios-pwa` lên VPS, commit & push `T213`.
