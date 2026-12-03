# Đặc tả T117 — Product-Grade Copy & Xóa Dev Clutter

## Acceptance Criteria
- **AC-01 (Không còn nút/chữ dev trên UI Web):** `/` không còn hiển thị `btn-hitbox-toggle`, `btn-clean-cache`, `"Tối ưu tài nguyên Web"`, `"Chơi thử ngay"`, `"Chế độ Khách Web"`, tọa độ thô `Vị trí (x, y)` hay nhãn `"email rác / 10 phút"`.
- **AC-02 (Thông báo lỗi email lịch sự, tự nhiên):** Backend `local_auth.py`, Web `portal.js` và Flutter `RealEmailValidator` vẫn chặn đầy đủ domain tạm (`mailinator`, `10minutemail`, `yopmail`...) nhưng hiển thị câu tự nhiên `"Vui lòng dùng địa chỉ email cá nhân đang hoạt động."`.
- **AC-03 (Verify toàn bộ test & live):** `pytest`, `flutter test`, `node --check`, và live `https://api.ieltsoasis.site` PASS.
