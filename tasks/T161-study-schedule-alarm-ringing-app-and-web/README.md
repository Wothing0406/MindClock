# T161 — Lịch Hẹn Giờ Học Reo Chuông Đúng Cơ Chế Báo Thức Trên Cả Android App & Web PWA (Cá Nhân + Nhóm Học + Gắn Chuông Trực Tiếp Lịch Tuần)

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Android App (`TodayScreen`, `DayScheduleTimelineCard`, `MindClockShellScreen`):**
     - Nâng cấp khu vực hẹn giờ trên `TodayScreen` thành thẻ rõ ràng **`Lịch hẹn giờ học`**, hiển thị **đếm ngược trực tiếp tới giờ reo**, hỗ trợ đặt nhanh khung giờ học (`14:00`, `19:30`, `20:00`, `20:30`, `21:00` hoặc giờ tùy chọn), chọn môn học và chọn chế độ **`Giải 1 câu tắt chuông`** (`AlarmMode.challenge`, `isExtraChallenge: true` — reo âm lượng tăng dần trên màn khóa, giải 1 câu môn đó để tắt chuông, tối đa 15 phút tự tắt) hoặc **`Tắt 1 chạm`**, kèm nút mở thẳng **`Hẹn nhóm`** (`CommitmentGroupScreen` có gắn `workspaceViewModel` để kèo nhóm lập tức lên lịch chuông thật).
     - Gắn trực tiếp cơ chế chuông báo thức vào **`Lịch tuần & Hẹn giờ học`** (`DayScheduleTimelineCard`): bật sẵn tùy chọn **`Tự reo chuông khi đến giờ học`** khi thêm nhanh lịch học (VD: `19:30 Học thêm Lý`) và thêm nút **Chuông 1 chạm (`Đang bật chuông` / `Bật chuông`)** trên từng dòng lịch học để bật/tắt báo thức hệ thống Android tương ứng.
  2. **Web App / iPhone PWA (`AlarmsAndGroupsScreen.tsx`, `WebAlarmRingerModal.tsx`, `App.tsx`, `sw.js`):**
     - Đổi nhãn điều hướng dưới thành **`Hẹn giờ & Nhóm`** và bổ sung thẻ nổi bật **`Lịch hẹn giờ học (Reo chuông)`** ngay đầu màn hình (khung giờ nhanh `14:00`, `19:30`, `20:00`, `20:30`, `21:00`, chọn môn, đếm ngược sống từng giây, đồng bộ Đồng hồ iPhone + Web Ringer).
     - Nâng cấp bộ canh giờ reo chuông trong `App.tsx` & `WebAlarmRingerModal.tsx`: kích hoạt chuông âm lượng tăng dần + rung thiết bị + thông báo hệ thống + tự tắt sau 15 phút cho **cả lịch hẹn học cá nhân lẫn lịch hẹn nhóm đã nhận**, kiểm tra bù khi mở lại tab (`visibilitychange`), hỗ trợ bấm **`Mở câu hỏi tắt chuông`** hoặc **`Vào ca học`**.
- **Nguồn yêu cầu:** Yêu cầu trực tiếp của người dùng ngày `2026-12-09` ("và lịch hẹn giờ học phải báo lên reo lên cơ chê như báo thức vậy và tôi chưa thấy tính năng này ở đâu").
- **Liên quan:** `T129`, `T153`, `T155`, `T160`.

## Cổng trước coding

- [x] Đã rà soát `today_screen.dart`, `day_schedule_timeline_card.dart`, `mindclock_shell_screen.dart`, `commitment_group_screen.dart`, `AlarmsAndGroupsScreen.tsx`, `WebAlarmRingerModal.tsx`, `App.tsx`.
- [x] Đã phân tích Luồng dữ liệu thật, 4 trạng thái UI và Điểm mù/Rủi ro (không ghi đè báo thức sáng chính giữ chuỗi nhờ `isExtraChallenge: true`, giữ nguyên `ValueKey` cũ cho regression test, chống nuốt chuông khi Safari background).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả thực tế, ngày/môi trường.
- [x] Docs chuẩn (`docs/00-start/01-hien-trang.md`) cập nhật & `check_task_records.py` PASS.
- [x] `handoff.md` ghi SHA đã push lên `origin/main`.
