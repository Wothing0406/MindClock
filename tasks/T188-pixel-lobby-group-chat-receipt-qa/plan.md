# Kế hoạch triển khai — T188

1. [x] Xây `services/api/app/services/pixel_chat_service.py`: khóa chat tự do trong ca (`403 CHAT_LOCKED_DURING_FOCUS`), 3 tín hiệu 1 chạm pixel (`focusing | cheer | break5`), lọc Lobby (`sanitize_lobby_matrix_template`), và `build_study_receipt` (chặn thưởng chuỗi sau `23h30` giờ VN).
2. [x] Thêm endpoint: `POST /v1/groups/{group_id}/chat/messages`, `GET /v1/groups/{group_id}/chat/messages`, `GET /v1/lobby/matrix-templates`, `POST /v1/shifts/receipt`.
3. [x] Thêm `PixelStudyReceiptCard.tsx` (theme gỗ ấm pixel `#f7eed6` / `#5c3d28`, 3 nút tín hiệu 1 chạm) và nối API client trong `apps/ios-pwa/src/lib/apiClient.ts`.
4. [x] Sửa cảnh báo `modern-web-guidance` `dark-mode` trong `apps/ios-pwa/src/styles.css` sang `color-scheme: light dark` và `light-dark(...)`.
5. [x] Chạy Regression QA toàn stack (Backend pytest `T182–T189`, Web PWA build/vitest/legacy-scan, Flutter analyze/test, Godot build script `py_compile`).
