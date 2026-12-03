# Đặc tả nhiệm vụ T105

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Asset mới cắt trong `assets/cafe_v2/` | Được chuyển bản runtime nhẹ vào `app/assets/cafe_v2/` (`characters`, `maps`, `items`, `badges`) và khai báo hợp lệ trong `app/pubspec.yaml` | `TC-01` |
| AC-02 | Vào Lobby Quán Cafe (`CafeHubScreen`) hoặc Mở Cài đặt Game | Hiện bộ chọn **6 Nhân vật MindClock** (`An Nhiên`, `Gia Huy`, `Linh Bạn Học`, `Anh Khoa IT`, `Ông Hòa Hoài Cổ`, `Thầy Kiên Toán`) kèm chiêu thức & avatar sprite, bấm chọn cập nhật `cafeCharacterId` và đồng bộ lên sân chơi 2D / Sảnh Đấu Trường | `TC-02` |
| AC-03 | Bấm cổng Thế giới song song / nút **Đấu Trường & Boss** tại Cafe (hoặc qua `MindClockShellScreen`) | Điều hướng vào `ArenaScreen` (nếu có `arenaViewModel`) với nút quay lại Quán Cafe an toàn | `TC-03` |
| AC-04 | Tung đòn hoặc trúng đòn trong `ArenaStageWidget` | Hiển thị đường đạn năng lượng bay vồng (`arena-projectile-*`), cụm tia va chạm & badge sát thương/hồi máu (`arena-hit-impact-*`) bằng màu `MindClockTheme` (0 hằng `Color(0x...)`), tắt animation khi `reduceMotion`/`skipEffects` | `TC-04` |
