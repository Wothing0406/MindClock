# Kế hoạch thực hiện — T161

- [x] Khởi tạo hồ sơ `tasks/T161-study-schedule-alarm-ringing-app-and-web/`.
- [x] Cập nhật Android Flutter (`today_screen.dart`, `day_schedule_timeline_card.dart`, `mindclock_shell_screen.dart`) bổ sung thẻ `Lịch hẹn giờ học` (reo chuông giải câu / chuông nhắc + đếm ngược + nút `Hẹn nhóm`) và nút bật/tắt chuông báo thức ngay trên từng dòng `Lịch tuần & Hẹn giờ học`.
- [x] Cập nhật Web PWA (`AlarmsAndGroupsScreen.tsx`, `WebAlarmRingerModal.tsx`, `App.tsx`, `types.ts`, `sw.js`) bổ sung thẻ `Lịch hẹn giờ học (Reo chuông)` có đếm ngược sống, hỗ trợ reo chuông cho cả lịch cá nhân và lịch nhóm đã nhận + mở câu hỏi hoặc vào ca học.
- [x] Viết/chạy test Flutter (`6/6 PASS`) + Vitest (`5/5 PASS`), rebuild container `ios-pwa` trên link tạm Docker (`https://corpus-suddenly-cons-patrol.trycloudflare.com` `200 OK`), build lại Release APK (`90,774,926` bytes), cập nhật `01-hien-trang.md`, kiểm tra `check_task_records.py` và push `origin/main`.
