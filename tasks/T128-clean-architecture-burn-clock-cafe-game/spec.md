# Spec T128 — Tái cấu trúc Sạch 3 Trụ Cột (`Báo thức` · `Game Cafe Đốt Giờ` · `Hồ sơ`) & Kiểm chứng Trực quan

## Acceptance Criteria

- **AC1 (Xóa sạch UI cũ trùng lặp, giữ nguyên 100% file asset):**
  - Xóa `study_space_screen.dart`, `arena_screen.dart`, `arena_stage_widget.dart`, `arena_lobby_panel.dart`, `arena_pvp_lobby.dart`.
  - Xóa 14 chip chữ NPC và 4 nút chữ D-pad bên dưới bản đồ trong `CafePlayableStageCard`.
  - Không xóa bất kỳ file PNG/audio/webp nào trong `app/assets/` hay `assets/`.

- **AC2 (Đồng hồ Đốt giờ thật `StudyFocusViewModel` là lõi của `Game Cafe`):**
  - Thanh điều hướng chính có 3 tab rõ chức năng: `Báo thức` · `Game Cafe` · `Hồ sơ` (trang `Menu & Cài đặt` riêng).
  - Trong `Game Cafe`, bộ đếm giờ đọc/ghi trực tiếp `StudyFocusViewModel` (`startSession`, `pauseSession`, `resumeSession`, `stopAndSaveSession` / `completeSession`): chọn môn + thời lượng (`15/25/45/60p`) + mẫu đồng hồ bàn -> nhân vật tự ngồi vào bàn học (`sit`), đồng hồ pixel trên bàn tích tắc theo thời gian thật, chuyển tab không mất giờ, chốt phiên thưởng **Xu Cafe thật** vào `GuestWorkspaceViewModel`.
  - Dùng Xu mua nước ở **Menu Order Barista** (hiện ly nước trên bàn) và đấu **Sân Boss 10 môn THPT** ngay trong thế giới 2D (cả dọc lẫn xoay ngang `16:9`).

- **AC3 (Kiểm chứng bằng Ảnh Render Thật & Đóng gói APK):**
  - Chạy thật bản build Flutter trên Chrome (`390×844` dọc & `844×390` ngang), chụp ảnh PNG thật từng màn hình, kiểm tra không tràn chữ / không vỡ bố cục / đúng tông màu Sáng ấm cho App & Gỗ-Đồng ấm cho Game Cafe, gửi kèm artifact hình ảnh cho User xem trực tiếp.
  - Đạt `flutter analyze --no-pub` (`0 issues`), `flutter test --no-pub`, `check_docs_links.py`, `check_task_records.py`, và đóng gói `app-release.apk`.
