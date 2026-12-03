# Đặc tả nhiệm vụ T112

## Vấn đề và kết quả mong muốn

- Hiện `equippedTitleVi` trên backend & App chỉ tự tính theo ngưỡng XP/streak (`_equipped_title_vi`), học sinh không thể tự chọn/gắn **Danh hiệu**, **Huy hiệu PNG**, hoặc chỉnh nhanh Biệt danh/Mục tiêu từ Tab Tôi hoặc Web Portal.
- `app/assets/cafe_v2/badges/*.png` (`6` ảnh) và `items/*.png` (`16` ảnh) chưa được trưng bày trên Web Portal & Profile Tab Tôi.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | User gọi `GET /v1/profile/showcase` hoặc `GET /v1/me` | Trả về `equippedTitleId`, `equippedTitleVi`, `equippedBadgeId`, cùng `availableTitles` & `availableBadges` ghi rõ `unlocked` theo tiến độ thật | TC-01 |
| AC-02 | User gửi `PATCH /v1/me` với `equippedTitleId` / `equippedBadgeId` đã mở khóa (hoặc `'auto'`) | Lưu DB (`user_community_profiles`) & phản hồi ngay ở `/me` và `/profile/showcase` trên cả Web & Mobile; từ chối (`403`/`422`) nếu chọn danh hiệu/huy hiệu chưa mở khóa | TC-02 |
| AC-03 | User mở Tab Tôi trên App (`MeGuestScreen`) | Hiển thị ảnh Badge thật cạnh Danh hiệu + nút **`Tuỳ chỉnh Danh hiệu & Hồ sơ`** mở bottom sheet cho phép chỉnh biệt danh, mục tiêu, lớp, danh hiệu, huy hiệu không tràn `320dp` 200% | TC-03 |
| AC-04 | User mở Web Portal (`/`), xem Showcase & đăng nhập đồng bộ | Hiển thị danh sách **6 Huy hiệu & 8 Vật phẩm** từ `/cafe-assets/` + cho phép chỉnh nhanh Danh hiệu/Huy hiệu/Hồ sơ lưu thẳng PostgreSQL qua `https://api.ieltsoasis.site` | TC-04 |
| AC-05 | Chạy Alembic migration `0012` trên SQLite + PostgreSQL live (`api-api-1`) | Không lệch `Base.metadata` (`compare_metadata == []`), backup/restore parity giữ nguyên, live HTTP E2E đạt `200 OK` | TC-05 |
