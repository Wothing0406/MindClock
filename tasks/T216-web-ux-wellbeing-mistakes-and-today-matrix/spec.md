# Spec — T216: P0 Web App UX Cleanup (Wellbeing, Real Mistake Queue, Today Matrix Card)

## Phân tích & Mở rộng
1. **Luồng dữ liệu thật:**
   - `WellbeingAndReviewPanel`: đọc `wakeTimeFromAlarm` (từ `hub?.alarms` đầu tiên đang bật), `loadStoredMistakes()` cho hàng đợi ôn câu sai thật (sắp theo số lần sai & thời gian, ưu tiên câu chưa ôn lại), gọi `onStartMistakeReview(subjectCode)` để mở thẳng `AiPracticeAndTutorScreen`.
   - `TodayDashboardScreen`: khi user đã đăng nhập (không phải khách), gọi `iosApi.fetchExamMatricesVault('personal')` (fallback `'group'`) lấy ma trận `active` đầu tiên có ô giáp, hiện thanh giáp + nút **Ôn tiếp** gọi `onOpenPractice({ subjectCode: m.subjectCode, initialTab: 'matrix' })` (hoặc `onOpenPractice`).
2. **4 trạng thái UI:**
   - (a) Đang tải: không chặn màn hình chính; thẻ Ma trận trên `TodayDashboardScreen` chỉ hiện khi tải xong và có ma trận `active`.
   - (b) Trống: khi chưa có câu sai → hiện 1 dòng thân thiện *"Chưa có câu sai nào cần ôn. Khi làm bài ở Báo thức, Quán học hoặc Luyện đề, câu sai sẽ tự gom về đây."*
   - (c) Lỗi/mất mạng: bắt lỗi im lặng ở fetch ma trận trên Hôm nay; nhịp ngủ tính cục bộ `computeLocalMctq` làm fallback.
   - (d) Nội dung câu sai/tên ma trận dài: cắt gọn `ellipsis` tối đa 1–2 dòng, nút `<= 4` từ.
3. **Điểm mù / Rủi ro:**
   - Không có dữ liệu câu sai trên máy mới → empty state rõ ràng, không hiện nút bấm rỗng.
   - Đổi giờ dậy trên báo thức → đồng bộ tự động vào `schoolWake` của `WellbeingAndReviewPanel` nếu user chưa tự sửa.

## Acceptance Criteria
- **AC-1:** Không còn khung chọn tay `Ý a/b/c/d` vô nghĩa trong `WellbeingAndReviewPanel.tsx`; thay bằng **Hàng đợi ôn câu sai thật** có nút `Ôn lại ngay` và empty state rõ ràng.
- **AC-2:** Khối `Nhịp ngủ` tự lấy giờ dậy từ báo thức đang bật, có 3 preset 1 chạm `Nếu–Thì`, và ẩn 4 ô cấu hình chi tiết vào toggle `Chi tiết nhịp ngủ`.
- **AC-3:** `TodayDashboardScreen.tsx` hiển thị thẻ gọn **Ma trận đang ôn** khi có ma trận `active`, với thanh giáp và nút `Ôn tiếp`.
- **AC-4:** Pass `tsc -b`, `vitest run` (gồm test mới cho T216), `vite build`, deploy `ios-pwa` lên VPS `100.127.204.9`, `check_task_records.py` OK, commit & push `T216`.
