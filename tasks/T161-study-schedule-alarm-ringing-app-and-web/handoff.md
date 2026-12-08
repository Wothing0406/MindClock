# Bàn giao nhiệm vụ — T161

- **Trạng thái cuối:** `done`
- **Các thay đổi chính:**
  1. **Android App (`app/lib/ui/features/guest_shell/views/today_screen.dart`, `day_schedule_timeline_card.dart`, `mindclock_shell_screen.dart`, `app/test/t161_study_schedule_alarm_ringing_test.dart`):**
     - Nổi bật thẻ **`Lịch hẹn giờ học`** ngay màn hình chính kèm đếm ngược sống, đặt nhanh khung giờ học (`14:00..21:00`), chọn môn, chọn chế độ **`Giải 1 câu tắt chuông`** (`AlarmMode.challenge`, `isExtraChallenge: true` — reo chuông tăng dần âm lượng trên màn khóa qua `AlarmRingService`, không đè `Báo thức Sáng Chính`) hoặc **`Tắt 1 chạm`**, và nút **`Hẹn nhóm`** mở thẳng `CommitmentGroupScreen`.
     - Nối **`Lịch tuần & Hẹn giờ học`** với chuông báo thức thật: tự bật chuông khi gõ thêm lịch mới (VD: `19:30 Học thêm Lý`) và gắn nút **`Đang bật chuông` / `Bật chuông`** trên từng dòng tiết học.
  2. **Web App / iPhone PWA (`apps/ios-pwa/src/components/AlarmsAndGroupsScreen.tsx`, `WebAlarmRingerModal.tsx`, `App.tsx`, `types.ts`, `public/sw.js`, `src/__tests__/iosPwa.test.tsx`):**
     - Đổi tab thành **`Hẹn giờ & Nhóm`**, bổ sung thẻ **`Lịch hẹn giờ học (Reo chuông)`** ngay đầu màn hình (đặt nhanh giờ học, đếm ngược sống, gộp cả lịch cá nhân lẫn kèo nhóm đã nhận).
     - Nâng cấp bộ canh giờ reo chuông âm lượng tăng dần + rung thiết bị + thông báo hệ thống + tự tắt sau 15 phút cho cả lịch hẹn học cá nhân và lịch nhóm, có cửa sổ bù 2 phút khi quay lại tab (`visibilitychange`).
- **Bằng chứng kiểm thử & đóng gói (`2026-12-09`, Windows 11):**
  - `flutter analyze --no-pub`: `No issues found!` · `flutter test`: `6/6` PASS.
  - `vitest run`: `5/5` PASS · `tsc -b && vite build`: sạch lỗi · Link tạm Docker `https://corpus-suddenly-cons-patrol.trycloudflare.com` `5/5` endpoint `200 OK` (`sw.js` `v5`).
  - Release APK: `dist/apk/mindclock-release.apk` & `dist/apk/mindclock-android.apk` (`90,774,926` bytes / `86.57 MB`, SHA256 `53A39CDD6A63323D78B33043A811CA39626EA202E9D92BEDCC561AB10EABD1C7`).
- **Rủi ro còn lại:** Cài bản APK mới (`SHA256: 53A39CDD...`) hoặc tải lại trang Web để nhận Service Worker `v5`.
- **Git / GitHub sync:** Đã push lên nhánh `origin/main` tại commit `8908d72` (`feat(T161): wire real alarm ringing & countdowns to study schedules across Android App and Web PWA`).
- **Điểm tiếp tục chính xác:** Kiểm thử trực tiếp chuông hẹn giờ học trên điện thoại hoặc xử lý yêu cầu tiếp theo.
