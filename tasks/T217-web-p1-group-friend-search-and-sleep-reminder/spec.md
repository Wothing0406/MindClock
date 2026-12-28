# Spec — T217: P1 In-Group Friend Search, Bedtime Reminder & FSRS-6 Mistake Priority

## Phân tích & Mở rộng
1. **Luồng dữ liệu thật:**
   - **Tìm & kết bạn trong nhóm (`CommitmentGroupsModal.tsx`):** nhập tên/biệt danh → `iosApi.searchStudents({ q })` → nút `Kết bạn` gọi `iosApi.sendFriendRequest(userId)` → cập nhật notice & ẩn/đổi nhãn nút `Đã gửi`.
   - **Nhắc ngủ 20p trước (`WellbeingAndReviewPanel.tsx`):** bấm `Bật nhắc ngủ` → xin quyền `Notification` qua `iosBridge.ts` đúng lúc bấm → lưu `{ enabled: true, bedTime }` trong `localStorage` → đặt `setTimeout` tính đến `bedTime - 20m` (nếu trong vòng 24h) gọi `sendLocalNotification` qua Service Worker.
   - **Ưu tiên FSRS-6 câu sai thật (`WellbeingAndReviewPanel.tsx`):** mỗi mục trong `loadStoredMistakes()` được tính khoảng thời gian `elapsedHours` từ `createdAtIso` → gắn nhãn `Ôn hôm nay` (`>= 24h`), `Sắp quên` (`>= 6h`), hoặc `Mới nhầm` (`< 6h`) và sắp ưu tiên cũ nhất (sắp quên nhất) lên đầu!
2. **4 trạng thái UI:**
   - (a) Đang tải: khóa nút `Tìm` / `Kết bạn` khi đang gọi API.
   - (b) Trống: không tìm thấy bạn → báo 1 dòng `Chưa tìm thấy bạn học phù hợp.`
   - (c) Lỗi / từ chối quyền thông báo: thông báo ngắn rõ lý do (`Trình duyệt chưa cấp quyền thông báo`), không crash.
   - (d) Tên dài / mọi nút `<= 4` từ: giữ quy tắc microcopy chặt (`Tìm bạn`, `Kết bạn`, `Bật nhắc ngủ`, `Tắt nhắc ngủ`).
3. **Điểm mù / Rủi ro:**
   - Trình duyệt iOS Safari ngoài Home Screen không hỗ trợ `Notification` API → kiểm tra `typeof Notification === 'undefined'` và báo nhẹ thay vì lỗi.
   - Mọi nút mới phải `<= 4` từ để không vi phạm suite kiểm microcopy `t169` & `iosPwa`.

## Acceptance Criteria
- **AC-1:** `CommitmentGroupsModal.tsx` có ô tìm bạn + nút `Tìm bạn` gọi `iosApi.searchStudents` và nút `Kết bạn` gọi `iosApi.sendFriendRequest`.
- **AC-2:** `WellbeingAndReviewPanel.tsx` có nút `Bật nhắc ngủ` / `Tắt nhắc ngủ` (`<= 4` từ), lưu trạng thái và hiển thị giờ nhắc `bedTime - 20p`.
- **AC-3:** `Câu sai cần ôn lại` xếp câu lâu chưa ôn (sắp quên nhất) lên trước và hiển thị nhãn `Ôn hôm nay` / `Sắp quên` / `Mới nhầm`.
- **AC-4:** Pass `tsc -b`, toàn bộ `vitest run` (gồm test mới T217), `vite build`, deploy `ios-pwa` lên VPS, `check_task_records.py`, commit & push `T217`.
