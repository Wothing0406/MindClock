# T096 — V2-01: 3 tab gọn, Popup câu hỏi báo thức & Cài đặt đồ họa/FPS

- **Trạng thái:** `verifying` (đã đạt toàn bộ Flutter analyze/widget tests trên Windows dev; chờ xác minh commit/push + kiểm thử APK Android thật nếu phát hành)
- **Mục tiêu:** Thực hiện lát cắt dọc `V2-01`: rút gọn shell còn 3 tab (`Hôm nay / Quán Cafe / Tôi`), bỏ tab `Luyện tập` & `Đấu trường` cũ và gỡ đóng gói `assets/game/` khỏi `pubspec.yaml` + avatar catalog; chuyển luồng `Mở câu hỏi` khi chuông thử thách reo sang **1 Popup câu hỏi duy nhất trên màn chính `Hôm nay`** (`Bỏ cuộc` ẩn tới lần sai rõ thứ 5, `Dừng khẩn cấp` luôn chạm được, khôi phục qua restart); thêm **Cài đặt đồ họa / FPS / Reduce Motion / Nhân vật Cafe** ở tab `Tôi`.
- **Nguồn yêu cầu:** Lộ trình v2 `V2-01` ([docs/00-start/09-lo-trinh-tai-cau-truc-v2.md](../../docs/00-start/09-lo-trinh-tai-cau-truc-v2.md)) và chỉ đạo chuyển sang task khác trong khi chờ quota tạo ảnh (`2026-12-03`).
- **Chủ sở hữu/reviewer:** Flutter/Android Feature Agent.
- **Phạm vi file dự kiến:**
  - `app/lib/domain/models/guest_workspace.dart`
  - `app/lib/ui/core/strings/app_strings.dart`
  - `app/lib/ui/core/widgets/mindclock_avatar_view.dart`
  - `app/lib/ui/features/guest_shell/view_models/guest_workspace_view_model.dart`
  - `app/lib/ui/features/guest_shell/views/mindclock_shell_screen.dart`
  - `app/lib/ui/features/guest_shell/views/today_screen.dart`
  - `app/lib/ui/features/guest_shell/views/me_guest_screen.dart`
  - `app/lib/ui/features/guest_shell/views/morning_question_popup_dialog.dart`
  - `app/lib/ui/features/cafe/views/cafe_hub_screen.dart`
  - `app/pubspec.yaml`
  - `app/test/` (test mới `t096_v2_01_tabs_popup_and_graphics_test.dart` và cập nhật các widget test shell cũ phụ thuộc `nav-practice`/`nav-arena`)
- **Liên quan:** Kế thừa `T095`; mở đường cho `V2-01b` (Smart TKB) và `V2-04` (Unity 2D URP).
- **Source refs đã đọc:** `AGENTS.md §3`, `docs/00-start/09-lo-trinh-tai-cau-truc-v2.md §V2-01`, `docs/01-product/14-tai-cau-truc-cafe-2d-va-popup-bao-thuc.md §1–2, §6 (V2-AC01)`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`.
- **Điểm tiếp tục:** Kiểm tra `check_docs_links.py` + `check_task_records.py`, stage đúng file của `T096` (loại trừ `.forge/`, `.idea/`, `assets/cafe_v2/` WIP), commit và push nhánh hiện tại; sau đó làm tiếp `V2-01b` (Smart TKB) hoặc quay lại gen sprite sheet chuyển động rõ khi quota ảnh hồi (`~17:15`).

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại (`mindclock_shell_screen.dart`, `today_screen.dart`, `alarm_ring_screen.dart`, `me_guest_screen.dart`, `guest_workspace.dart`, `app_strings.dart`, `pubspec.yaml`).
- [x] Đã xác định mâu thuẫn/điểm chưa rõ và cập nhật hoặc ghi quyết định.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt ở mức Flutter widget/unit test (phần build APK & test trên thiết bị Android thật được ghi rõ trong `handoff.md`).
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường; test không chạy có lý do.
- [x] Docs chuẩn/API/schema được cập nhật nếu hành vi thay đổi (`docs/00-start/01-hien-trang.md`).
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.
