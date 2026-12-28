# Handoff — T216

- **Trạng thái:** `done`
- **Ngày hoàn tất:** 2026-12-28
- **Tóm tắt thay đổi:**
  - `WellbeingAndReviewPanel.tsx`: gỡ hoàn toàn khung bấm tay `Ý a/b/c/d` mô phỏng rời rạc; thay bằng **Câu sai cần ôn lại** đọc từ `loadStoredMistakes()` có nút **Ôn ngay** và empty state rõ ràng; thu gọn **Giờ đi ngủ & kế hoạch tối** tự lấy giờ dậy từ báo thức đang bật, tính ngay thời lượng ngủ dự kiến + 3 preset 1 chạm `<= 4` từ, ẩn bảng chi tiết MCTQ vào nút `Chi tiết nhịp ngủ`.
  - `ProfileScreen.tsx`: truyền `wakeTimeFromAlarm` từ `hub?.alarms` và `onStartMistakeReview={onOpenMistakeRepair}`.
  - `TodayDashboardScreen.tsx` & `App.tsx`: thêm thẻ gọn **Ma trận đang ôn** (thanh giáp + nút **Ôn tiếp** mở thẳng tab `matrix`).
- **Kiểm thử (2026-12-28):**
  - `apps/ios-pwa`: `tsc -b`, `vitest run` (`14/14` files, `39/39` tests, gồm `t216WellbeingAndTodayMatrix.test.tsx`), `vite build` (`2.98s`).
  - Live VPS `100.127.204.9`: `selfhost-ios-pwa-1` `healthy`, `ROOT=200`.
- **Rủi ro / Việc chưa làm:**
  - Đây là gói **P0** trong `web_app_ux_roadmap_plan.md`; các mục **P1/P2** (Web Push nhắc ngủ/nhóm, mời bạn bằng mã ngắn trong nhóm, tách nhỏ `AiPracticeAndTutorScreen.tsx` & `TodayDashboardScreen.tsx`, Weekly Recap) chưa triển khai.
- **Điểm tiếp tục chính xác:** Mở `mindclock.online` kiểm tra trực quan trang `Hôm nay` & `Hồ sơ`, sau đó triển khai P1 nếu cần.
