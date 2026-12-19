# Tests & Fixbug QA Plan — T188

| TC | Maps to | Kịch bản kiểm thử & Bug thường gặp | Status |
|---|---|---|---|
| TC-1 | AC-1 | Gửi tin chat tự do khi `phase='focus_running'` → backend trả `403 CHAT_LOCKED_DURING_FOCUS` | PASS (`test_t188_pixel_chat_lobby_receipt.py`) |
| TC-2 | AC-1 | Gửi 3 tín hiệu pixel (`focusing | cheer | break5`) → chấp nhận `isOneTap: true`; người ngoài nhóm bị `403` | PASS (`test_t188_pixel_chat_lobby_receipt.py` + `t188PixelReceipt.test.tsx`) |
| TC-3 | AC-2 | Đăng Ma trận mẫu ra Lobby → lọc sạch `source_text`, `sourceFileName` và email | PASS (`test_t188_pixel_chat_lobby_receipt.py`) |
| TC-4 | AC-3 | Ca kết thúc lúc `23h45` VN → lưu đủ `45` phút, `streakBonusAwarded == false`; ca `19h45` → `true` | PASS (`test_t188_pixel_chat_lobby_receipt.py`) |
| TC-5 | AC-3 | Giới hạn vé dời ca chung `<= 2/tuần` (`429 RESCHEDULE_LIMIT_REACHED`) | PASS (`test_t189_group_sprint_alarm_sync.py`) |
| TC-6 | AC-4 | Regression toàn stack `T182–T189`: Backend, Web PWA, Flutter, Godot `py_compile` | PASS (xem bảng kết quả bên dưới) |
| TC-7 | AC-4 | Theme gỗ ấm pixel (`PixelStudyReceiptCard`), `light-dark()` CSS (`0 findings` `modern-web-guidance`) | PASS (`legacy-scan`: `0 findings`) |

## Kết quả Regression QA toàn stack (2026-12-19)
- Backend pytest (`T182`–`T189`): **`9 passed, 1 warning in 32.51s`**.
- Web PWA `tsc -b && vite build`: **clean in `4.12s` (66 modules)**.
- Web PWA Vitest: **`10 passed (10)` files / `31 passed (31)` tests**.
- Web PWA `modern-web-guidance legacy-scan`: **`totalFindings: 0`** (41 scanned files).
- Flutter `flutter analyze`: **`No issues found! (ran in 76.0s)`**.
- Flutter `flutter test test/t184_ai_quota_backup_test.dart`: **`+2: All tests passed!`**.
- Godot `py_compile scripts/build_godot_cafe.py`: **exit 0**.
