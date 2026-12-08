# Nhật ký làm việc — T161

- `2026-12-09`: Khởi tạo hồ sơ `T161` sau khi phát hiện `Lịch tuần của bạn` trên Android chỉ lưu checklist tĩnh không reo chuông, nút `Hẹn học nhóm` bị ẩn sau pet nổi và Web PWA chưa tách rõ thẻ `Lịch hẹn giờ học` kèm đếm ngược & chuông reo cho cả kèo nhóm.
- `2026-12-09`: Triển khai `Lịch hẹn giờ học` trên `TodayScreen` + nối trực tiếp `DayScheduleTimelineCard` vào `AlarmSchedulerService` (`isExtraChallenge: true`); tinh gọn dải chip cuộn ngang trong bottom sheet để nút `Đặt chuông hẹn học` luôn nằm gọn trong màn hình `390×844` không cần cuộn (`6/6` Flutter tests PASS sạch không cảnh báo).
- `2026-12-09`: Triển khai thẻ `Lịch hẹn giờ học (Reo chuông)` + đếm ngược sống + bộ canh giờ cả lịch cá nhân lẫn lịch nhóm trên Web PWA (`5/5` Vitest PASS), redeploy lên `https://corpus-suddenly-cons-patrol.trycloudflare.com` (`sw.js` `v5`) và đóng gói Release APK mới (`90,774,926` bytes).
