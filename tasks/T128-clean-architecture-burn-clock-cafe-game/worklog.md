# Worklog T128

- **Khởi tạo & chốt kiến trúc (`2026-12-04`):** Chốt 2 quyết định kiến trúc với User qua `ask_question`: (1) Đồng hồ Đốt giờ (`StudyFocusViewModel`) là lõi trong `Game Cafe`, 3 tab chính `[Báo thức]` · `[Game Cafe]` · `[Hồ sơ]` (tách riêng `Menu & Cài đặt`); (2) Xóa hẳn các màn UI cũ trùng lặp (`StudySpaceScreen`, `ArenaScreen` cùng 5 widget phụ, tổng ~7.820 dòng) nhưng giữ nguyên 100% file asset, và kiểm chứng bằng ảnh chụp màn hình render thật.
- **Vòng sửa lỗi thực tế qua kiểm thử & soi ảnh render:**
  1. Phát hiện & sửa lỗi tràn ngang `RenderFlex` ở `320dp` chữ `200%` tại `cafe_playable_canvas.dart` bằng `Flexible` + `TextOverflow.ellipsis`.
  2. Phát hiện & sửa lỗi mất nút `Nhận +Xu!` khi đồng hồ chạm `00:00` (`StudyFocusStatus.completed.isTerminal == true` làm ẩn `cafe-inroom-clock-bar` trước khi kịp nhận thưởng) và lỗi vùng bấm nút máy ảnh (`me-pick-avatar-btn`) bị tràn khỏi `Stack` `132px` trên `MeGuestScreen`.
  3. Kết xuất & tự soi trực quan 8 ảnh PNG (`390×844` dọc & `844×390` ngang `16:9`): thu gọn 4 hàng chip khu vực trên map còn 1 thanh ngang mảnh, lọc nhãn NPC ở `cafe-main` chống đè chữ, tự đặt nhân vật ngồi đúng ghế bàn học/bàn tròn/vòng ma pháp Boss, kẹp nhãn cổng không cắt mép và thay toàn bộ icon vector trên `MeGuestScreen` & `AppSettingsScreen`.
