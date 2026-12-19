# Bàn giao — T188

- **Trạng thái cuối:** `done` (backend + Web PWA + Regression QA toàn stack đạt 100%).
- **Thay đổi chính:**
  - Backend: `services/api/app/services/pixel_chat_service.py`, `services/api/app/schemas.py`, `services/api/app/routes/v1.py`, `services/api/tests/test_t188_pixel_chat_lobby_receipt.py`.
  - Web PWA: `apps/ios-pwa/src/components/PixelStudyReceiptCard.tsx`, `apps/ios-pwa/src/lib/apiClient.ts`, `apps/ios-pwa/src/styles.css` (`light-dark()` fix), `apps/ios-pwa/src/__tests__/t188PixelReceipt.test.tsx`.
- **Test / Ngày / Môi trường:**
  - Backend pytest (`T182`–`T189`): `9 passed, 1 warning in 32.51s`.
  - Web PWA: `vite build` clean (`4.12s`), Vitest `10/10 files (31 tests)`, `modern-web-guidance` `totalFindings: 0` (41 files).
  - Flutter: `flutter analyze` `No issues found!`, `t184_ai_quota_backup_test.dart` `+2 passed`.
  - Godot: `py_compile scripts/build_godot_cafe.py` exit 0.
- **Lưu ý triển khai / điểm tiếp tục:**
  - Khi deploy lên VPS PostgreSQL thật, cần chạy `alembic upgrade head` để áp dụng các migration `0018`, `0019`, `0020`, `0021`.
  - Khi scale backend nhiều worker, chuyển `group_pixel_chat` và `mid_check_seen` từ `app.state` sang Redis/DB.
  - Cần test chuông offline trên máy Android thật (`AlarmRingService`) sau khi đồng bộ lịch từ `T189`.
