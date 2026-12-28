# T216 — P0 Web UX: Sửa khối Nhịp ngủ & Hàng đợi ôn câu sai thật, thêm thẻ Ma trận 1 chạm ở Hôm nay

- **Trạng thái:** `done`
- **Ngày tạo:** 2026-12-28
- **Phụ trách:** MindClock Agent

## Mục tiêu
Triển khai gói **P0** từ kế hoạch đã duyệt (`web_app_ux_roadmap_plan.md`):
1. Gỡ hẳn khối bấm tay `Ý a/b/c/d` mô phỏng rời rạc trong `WellbeingAndReviewPanel.tsx`, thay bằng **Hàng đợi ôn câu sai thật (FSRS-6)** đọc từ `loadStoredMistakes()` với nút **Ôn ngay** mở thẳng luyện đề môn đó.
2. Thu gọn khối **Nhịp ngủ & kế hoạch tối**: tự lấy giờ dậy từ báo thức đang bật (`hub.alarms`), hiển thị ngay ước lượng giấc ngủ 1 dòng + nút chọn nhanh 1 chạm cho `Kế hoạch tối` (`Nếu–Thì`), ẩn bảng thông số chi tiết vào nút mở rộng `Chi tiết nhịp ngủ`.
3. Thêm thẻ gọn **Ma trận đang ôn** trên `TodayDashboardScreen.tsx` (chỉ hiện khi user có ma trận `active`), hiện thanh giáp + nút **Ôn tiếp** mở thẳng tab `Ma trận`.
