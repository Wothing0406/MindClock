# Plan — T216

1. Thiết kế lại `WellbeingAndReviewPanel.tsx`: gỡ khung mô phỏng `Ý a/b/c/d`, thay bằng Hàng đợi ôn câu sai thật (`loadStoredMistakes()`), thu gọn thẻ `Nhịp ngủ` tự lấy `wakeTimeFromAlarm` + 3 preset 1 chạm `Nếu–Thì` + nút mở rộng `Chi tiết nhịp ngủ`.
2. Nối `wakeTimeFromAlarm` & `onStartMistakeReview` từ `App.tsx` → `ProfileScreen.tsx` → `WellbeingAndReviewPanel.tsx`.
3. Thêm thẻ gọn `Ma trận đang ôn` (thanh giáp + nút `Ôn tiếp`) vào `TodayDashboardScreen.tsx`.
4. Viết unit test `apps/ios-pwa/src/__tests__/t216WellbeingAndTodayMatrix.test.tsx`, chạy `tsc -b`, `vitest run`, `vite build`.
5. Bump `CURRENT_WEB_BUILD_ID` / `SHELL_CACHE` (hoặc giữ `2026.12.28-t216` / `v21`? Giữ gọn: chỉ deploy `ios-pwa`, không cần đổi Android APK version!), deploy lên VPS, kiểm chứng `HTTP 200`, cập nhật `walkthrough.md`, commit & push `T216`.
