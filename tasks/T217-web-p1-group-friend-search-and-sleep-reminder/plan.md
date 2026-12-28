# Plan — T217

1. Thêm thanh tìm & gửi lời mời kết bạn nhanh (`iosApi.searchStudents` + `iosApi.sendFriendRequest`) vào `CommitmentGroupsModal.tsx`.
2. Thêm nút `Bật nhắc ngủ` / `Tắt nhắc ngủ` (dùng `iosBridge.ts` Notification/SW) + sắp xếp ưu tiên FSRS-6 (`Ôn hôm nay` / `Sắp quên` / `Mới nhầm`) trong `WellbeingAndReviewPanel.tsx`.
3. Cập nhật test `t216WellbeingAndTodayMatrix.test.tsx` (hoặc thêm `t217P1GroupFriendAndSleepReminder.test.tsx`), chạy `tsc -b`, toàn bộ `vitest run`, `vite build`.
4. Deploy `ios-pwa` lên VPS `100.127.204.9`, verify `HTTP 200`, cập nhật `walkthrough.md`, `check_task_records.py`, commit & push `T217`.
