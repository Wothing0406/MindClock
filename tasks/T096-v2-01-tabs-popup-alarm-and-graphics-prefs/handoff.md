# Bàn giao nhiệm vụ T096 — V2-01

- **Trạng thái cuối:** `verifying` (đạt 100% Flutter analyze & widget/unit test cho `V2-01`; chưa build APK test trên 2 máy Android vật lý).
- **Đã làm:**
  1. Rút gọn `MindClockShellScreen` còn 3 tab `Hôm nay` (`nav-today`), `Quán Cafe` (`nav-cafe`), `Tôi` (`nav-me`); bỏ `Luyện tập` & `Đấu trường` cũ khỏi thanh điều hướng và rút `today-feature-directory` còn 4 ô v2.
  2. Tạo `MorningQuestionPopupModal` hiển thị **duy nhất 1 Popup câu hỏi** ngay trên `Hôm nay` khi bấm `Mở câu hỏi` hoặc khi mở lại app còn `activeOpenOccurrenceToday` đang chờ; ẩn độ khó/tự luyện, gợi ý mở từ lần sai rõ thứ 3, `Bỏ cuộc` chỉ xuất hiện từ lần sai rõ thứ 5, `Dừng khẩn cấp` luôn chạm được.
  3. Tạo `CafeHubScreen` làm cổng tab `Quán Cafe` kết nối `StudySpaceScreen` không mất timer đang chạy; giữ sẵn trạng thái cho bước nhúng Unity 2D ở `V2-04`.
  4. Bổ sung `CafeGraphicsSettings` (`graphicsQuality`: `low|medium|high`, `targetFps`: `30|60`, `reduceMotion`, `cafeCharacterId`: `an-nhien|gia-huy`) vào `GuestWorkspace` (`schemaVersion: 3`, tương thích ngược v2) và card `Cài đặt đồ họa & Quán Cafe` ở `MeGuestScreen`.
  5. Gỡ 29 khai báo `assets/game/...` khỏi `app/pubspec.yaml` và 3 tướng tu tiên khỏi `MindClockAvatarCatalog` (vẫn giữ avatar gốc `app/assets/avatars/`).
- **File/code/docs thay đổi:**
  - `app/lib/domain/models/guest_workspace.dart`, `app/lib/ui/core/strings/app_strings.dart`, `app/lib/ui/core/widgets/mindclock_avatar_view.dart`, `app/lib/ui/features/guest_shell/view_models/guest_workspace_view_model.dart`
  - `app/lib/ui/features/guest_shell/views/{mindclock_shell_screen.dart,today_screen.dart,me_guest_screen.dart,morning_question_popup_dialog.dart}`, `app/lib/ui/features/cafe/views/cafe_hub_screen.dart`, `app/lib/ui/features/arena/views/arena_screen.dart`, `app/pubspec.yaml`
  - `app/test/t096_v2_01_tabs_popup_and_graphics_test.dart` + đồng bộ 8 file test shell/directory/avatar cũ (`custom_avatar_and_audio_picker_test.dart`, `personal_flow_real_service_test.dart`, `solo_arena_widget_test.dart`, `study_focus_local_test.dart`, `t062`, `t076`, `t092`, `t093`, `guest_flow_widget_test.dart`)
  - `docs/00-start/01-hien-trang.md`, `tasks/T096-v2-01-tabs-popup-alarm-and-graphics-prefs/*`
- **Test đã chạy:**
  - `cd app; flutter analyze --no-pub` → `No issues found!` (`03/12/2026`, Windows 11).
  - `cd app; flutter test --no-pub -j 1` → **204/204 PASS, 0 failed** (`03/12/2026`, Windows 11; chi tiết tại [tests.md](tests.md)).
- **Test chưa chạy/giới hạn:**
  - Chưa build APK / kiểm thử chuông báo thức thật trên 2 máy Android vật lý; chưa chạy `pytest` backend do không sửa `services/api/`.
- **Rủi ro còn lại:** Các file `practice_session_screen.dart` và `arena/` vẫn giữ trong source (nhưng không gắn vào 3 tab chính) cho đến khi `V2-07/V2-08` thay bằng Boss Raid & PvP trên Unity; `solo_arena_widget_test.dart` đã chuyển sang mount trực tiếp `ArenaScreen` và test bundle `app/assets/arena/`.
- **Điểm tiếp tục chính xác:** Kiểm tra `check_docs_links.py` & `check_task_records.py`, rà `git diff` để commit + push riêng các file thuộc `T096` (không gộp `.forge/`, `.idea/`, `assets/cafe_v2/` WIP), sau đó làm tiếp `V2-01b` (Smart TKB) hoặc gen sprite sheet nhân vật khi quota/billing mở.
- **Git:** nhánh `main`, commit code/test/docs `39ccc17` (`39ccc17ec4d26f84a950e7fbcad0a9f53a4195cc`) đã push và xác minh trên `origin/refs/heads/main`.
