# Nhật ký thực hiện và vòng sửa T102

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-03 | Đọc `me_guest_screen.dart` và `cafe_hub_screen.dart` | Setting App và Setting Game đang xếp xen kẽ trên `MeGuestScreen`, `CafeHubScreen` chưa mở chỉnh chi tiết 3 bus âm lượng/đồ họa tại chỗ | Tách `CafeGameSettingsPanel` dùng chung & phân 2 khu App vs Game | `flutter analyze` **0 issues**, `flutter test`: **230/230 passed** | Ghim header nút X của sheet để không bị cuộn mất trên màn 320dp và chạy lại `T102` + push |
