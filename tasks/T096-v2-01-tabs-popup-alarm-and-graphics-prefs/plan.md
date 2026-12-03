# Kế hoạch thực hiện T096 — V2-01

## Điểm bắt đầu

- Code hiện tại: `MindClockShellScreen` đang render 4 tab (`TodayScreen`, `PracticeSessionScreen`, `ArenaScreen`, `MeGuestScreen`), `app/pubspec.yaml` đang đóng gói `assets/game/`, `GuestWorkspace` chưa có `cafeSettings`.
- Baseline kiểm thử trên Windows: vừa chạy `flutter test --no-pub test/t095_clean_copy_normal_alarm_and_daily_cap_test.dart`.

## Các bước nhỏ

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Kiểm tra baseline test + xác định tất cả widget test đang dùng `nav-practice` / `nav-arena` / `assets/game/` | Liệt kê đủ các test ảnh hưởng | [x] |
| 2 | Bổ sung `CafeGraphicsPrefs` vào `guest_workspace.dart` & `guest_workspace_view_model.dart` | Serialize/deserialize tương thích ngược v2, lưu `SharedPreferences` | [x] |
| 3 | Dọn `assets/game/` khỏi `app/pubspec.yaml` & `mindclock_avatar_view.dart`; thêm `navCafe` trong `app_strings.dart` | Không còn asset tu tiên trong `pubspec.yaml`, avatar preset an toàn | [x] |
| 4 | Tạo `morning_question_popup_dialog.dart` và `cafe_hub_screen.dart`; tái cấu trúc `mindclock_shell_screen.dart` thành 3 tab + Popup báo thức; cập nhật `today_screen.dart` + thêm Cài đặt đồ họa/FPS ở `me_guest_screen.dart` | 3 tab gọn, bấm `Mở câu hỏi` bật duy nhất 1 Popup, responsive `320dp`, `Dừng khẩn cấp` luôn bấm được | [x] |
| 5 | Viết `t096_v2_01_tabs_popup_and_graphics_test.dart` (AC-01..AC-05) & cập nhật các test shell cũ bị đổi tab; chạy `flutter analyze --no-pub`, `flutter test --no-pub -j 1`, `check_docs_links.py`, `check_task_records.py` | 0 lỗi analyze, toàn bộ 204/204 Flutter tests đạt | [x] |

## Rủi ro và đường lui

- **Rủi ro vòng đời Dialog Popup:** Nếu mở `showDialog` trùng nhiều frame trong `build` có thể mở chồng 2 dialog hoặc crash khi chuyển màn hình. Cách xử lý: hoặc gắn `_MorningQuestionPopupOverlay` điều khiển bằng state (`_popupVisible`) trong `Stack` trên tab `Hôm nay` (khi active ring tắt đi hoặc occurrence mở), hoặc quản lý `_isMorningPopupOpen` một chiều có guard `WidgetsBinding.instance.addPostFrameCallback`. Dùng Modal Barrier overlay điều khiển thuần state trong `Stack` (hoặc `Dialog` guarded) còn giúp **khôi phục tức thì qua restart app** mà không bị lệch route Navigator!
- **Rủi ro các test cũ:** Một số widget test cũ (`guest_flow_widget_test.dart`, `solo_arena_widget_test.dart`, `personal_flow_real_service_test.dart`, `t062`, `t064`, `t076`, `t079`, `t083`, `t087`) có thể tìm `nav-practice`/`nav-arena` hoặc `assets/game/`. Nếu xóa `nav-practice`/`nav-arena`, cập nhật rõ mục đích v2 trên các test điều hướng hoặc giữ test logic domain tương ứng, không âm thầm xóa assertion về bất biến báo thức/AI/auth.
