# Đặc tả nhiệm vụ T102

## Vấn đề và kết quả mong muốn

Trước `T102`, trên `MeGuestScreen` (tab `Tôi`), các nút cài đặt App (quyền báo thức, chỉnh TKB, reset app) và cài đặt Game Quán Cafe (đồ họa, FPS, BGM/SFX/Voice, Mute) đang đặt lẫn chưa phân nhóm rõ ràng; đồng thời trên `CafeHubScreen` (tab `Quán Cafe`) người dùng chưa mở được bảng chỉnh 3 thanh trượt BGM/SFX/Voice & Đồ họa Game trực tiếp ngay tại Quán Cafe.

Sau `T102`:
1. Trên `MeGuestScreen`, có 2 nhóm cài đặt tách biệt rõ ràng: **Setting Ứng dụng (App & Báo thức)** (`me-app-settings-section`) và **Setting Game (Quán Cafe & Đấu trường)** (`me-game-settings-section`), kèm thanh chuyển lọc (`Tất cả` / `Cài đặt App` / `Cài đặt Game`).
2. Trên `CafeHubScreen`, có nút mở Sheet **Cài đặt Game Quán Cafe** (`cafe-open-game-settings-sheet`) chỉnh trực tiếp Đồ họa, FPS, Reduce Motion, Nhân vật và 3 thanh âm lượng + Mute Game tại chỗ, đồng bộ tức thì vào `CafeGraphicsSettings` mà không trộn Setting App/Báo thức.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Mở tab `Tôi` (`MeGuestScreen`) | Thấy 2 khu tách biệt rõ `me-app-settings-section` và `me-game-settings-section`; bấm lọc `Chỉ Setting App` ẩn `me-graphics-settings-card`; bấm `Chỉ Setting Game` ẩn phần quyền báo thức/dữ liệu App | `TC-01` |
| AC-02 | Mở tab `Quán Cafe` (`CafeHubScreen`) và bấm `cafe-open-game-settings-sheet` | Mở modal sheet chỉ chứa `Cài đặt Game` (3 bus Âm lượng + Preset + Mute + Đồ họa/FPS/Nhân vật), chỉnh thay đổi lưu thẳng qua `onUpdateCafeSettings` | `TC-02` |
| AC-03 | Render trên màn hình hẹp `320x760` | Không overflow, nút bấm/slider hoạt động mượt cả hai nơi | `TC-03` |
