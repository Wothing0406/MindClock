# T213 — Port Ma trận & Đề cương sang Flutter Android & Bật OCR ảnh đề cương

- **Trạng thái:** `done`
- **Ngày tạo:** 2026-12-28
- **Phụ trách:** MindClock Agent

## Mục tiêu
1. Bật OCR ảnh chụp đề cương/ma trận (`JPEG`/`PNG`/`WebP`) trên `POST /v1/matrices/upload` dùng `GeminiService._generate_with_fast_fallback(prefer_vision=True)`, fail-closed khi thiếu key/mock mode/429 (PDF/DOCX/TXT vẫn đọc local, 0 tốn quota).
2. Port đầy đủ màn **Ma trận & Đề cương** sang Flutter Android (`app/lib/`): tạo/dán văn bản hoặc tải file/ảnh, checklist xác nhận, lọc môn, xóa 2 bước, xem dự đoán, làm bài `Ôn nhanh`/`Phá giáp` inline, gửi cho nhóm.
3. Gắn entry point gọn tại `MeGuestScreen` và `CommitmentGroupScreen`, và tự động truyền `activeMatrix*` vào `GodotCafeFullscreenHost`.
