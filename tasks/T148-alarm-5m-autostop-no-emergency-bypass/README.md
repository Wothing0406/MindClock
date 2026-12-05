# T148 — Thay Dừng khẩn cấp ở báo thức thử thách bằng tăng dần âm lượng & tự tắt sau 15 phút

- **Trạng thái:** `done`
- **Mục tiêu:** Loại bỏ hoàn toàn chỉ dẫn/lối tắt `Dừng khẩn cấp` ở Báo thức Sáng Chính (`mode = challenge`), đồng thời thêm cơ chế `AlarmRingService` tăng dần âm lượng (`60s` từ `20%` lên `100%`) và tự động tắt âm/rung sau **15 phút (`900_000 ms`)** reo liên tục nếu người dùng không mở/hoàn thành câu hỏi, đồng bộ docs & tests.
- **Nguồn yêu cầu:** Yêu cầu trực tiếp từ Long (`2026-12-05`): bỏ `Dừng khẩn cấp` chống trì hoãn, cho chuông tăng dần âm lượng và reo/rung liên tục tối đa **15 phút** rồi tự động tắt nếu không chịu hoàn thành câu hỏi.
- **Chủ sở hữu/reviewer:** AI Coding Agent / Long.
- **Phạm vi file dự kiến:**
  - `app/android/app/src/main/kotlin/com/mindclock/app/AlarmRingService.kt`
  - `app/android/app/src/main/kotlin/com/mindclock/app/AlarmRingActivity.kt`
  - `app/android/app/src/test/kotlin/com/mindclock/app/AlarmRingPrivacyAndStateTest.kt`
  - `app/lib/ui/core/strings/app_strings.dart`
  - `app/lib/ui/features/guest_shell/views/alarm_ring_screen.dart`
  - `app/lib/ui/features/personal_flow/views/practice_session_screen.dart`
  - `app/lib/ui/features/guest_shell/view_models/guest_workspace_view_model.dart`
  - `app/test/t148_alarm_autostop_and_clean_ring_test.dart`
  - `AGENTS.md`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/02-bao-thuc-android.md`, `docs/00-start/01-hien-trang.md`
- **Liên quan:** `T129`, `T130`
- **Source refs đã đọc:** `.agents/skills/mindclock-android-native/SKILL.md`, `AGENTS.md §2–5`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/02-bao-thuc-android.md`, `AlarmRingActivity.kt`, `AlarmRingService.kt`, `AlarmFireReceiver.kt`, `alarm_ring_screen.dart`, `morning_question_popup_dialog.dart`, `app_strings.dart`.
- **Điểm tiếp tục:** Kiểm tra AD01/AD05 trên máy Android thật (15 phút auto-timeout + tăng dần âm lượng trên màn khóa).

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại.
- [x] Đã xác định mâu thuẫn/điểm chưa rõ và cập nhật hoặc ghi quyết định (`AGENTS.md §2`).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường.
- [x] Docs chuẩn được cập nhật.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.
