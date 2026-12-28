# T219 — Đồng bộ đầy đủ T218 sang Android Flutter, nâng phiên bản phát hành & rebuild APK

- **Trạng thái:** `done`
- **Mục tiêu:** Đồng bộ sửa lỗi LaTeX, khóa hình minh họa theo môn, luồng Báo thức → Bàn học đúng môn, Wellbeing gọn sạch sang Flutter Android; nâng đồng bộ `2026.12.28-t219` / `mindclock-ios-shell-v21` / Android `0.3.2+5`, build lại APK release và deploy lên VPS.
- **Nguồn yêu cầu:** Người dùng yêu cầu hoàn thiện nốt cho cả Android và Web App — 2026-12-28.
- **Phạm vi file dự kiến:** `app/lib/**`, `app/pubspec.yaml`, `apps/ios-pwa/public/sw.js`, `apps/ios-pwa/src/lib/updateChecker.ts`, `services/api/app/routes/v1.py`, `services/ios_web_api/app/routers.py`.
- **Điểm tiếp tục:** Đã hoàn thành cả Android APK `0.3.2+5` và Web `2026.12.28-t219`, kiểm chứng và deploy live.
