# Đặc tả nhiệm vụ — T154 (`/poteto-mode` Refactoring trên `app/lib`)

## Vấn đề và kết quả mong muốn

Sau chuỗi nâng cấp từ prototype sang kiến trúc 3 tab (`Hôm nay`, `Quán Cafe` chạy native `GodotCafeFullscreenHost`, `Tôi` + `CommitmentGroupScreen` + `DiagnosticPracticeSheet` + `MorningQuestionPopupModal`), thư mục `app/lib` đang gánh `143` file (`62.106` dòng), trong đó có:
1. **19 file (`4.761 LOC`) hoàn toàn không thể truy cập (`unreachable`) từ `main.dart`** (các màn hình cũ đã bị thay thế như `practice_session_screen.dart`, `circular_sleep_clock_picker.dart`, `today_pet_card.dart`, `streak_detail_sheet.dart`, `daily_report_sheet.dart`, `study_room_session_panel.dart`, `arena_cosmetic_store.dart`, `arena_lobby_models.dart`, `pvp_arena_view_model.dart`, ...).
2. **Dây nối chết (`dead wiring`) trong `app.dart` và `mindclock_shell_screen.dart`:** khởi tạo `SoloArenaViewModel` và `PvpGateway` truyền vào `MindClockShellScreen` nhưng không bao giờ đọc (`~1.520 LOC`).
3. **Hệ thống Canvas 2D Flutter pre-Godot (`~11.745 LOC`) nằm sau nhánh `!GodotCafeFullscreenHost.shouldUseNativeGodotView`:** trên Android sản phẩm thật, 100% người dùng chạy `GodotCafeFullscreenHost` (`AndroidView('com.mindclock.app/godot_cafe_view')`). Toàn bộ `cafe_playable_canvas.dart` (`3.675 LOC`), `cafe_in_game_overlays.dart` (`1.923 LOC`), `cafe_quest_and_pact_sheet.dart` (`1.123 LOC`), `boss_question_pool.dart` (`900 LOC`), `cafe_npc_dialogue_sheet.dart` (`784 LOC`), `cafe_subject_quiz_service.dart` (`662 LOC`), `debug_fixture_cafe_npc_gateway.dart` (`548 LOC`), `cafe_movement_engine.dart` (`446 LOC`), `cafe_map_spec.dart` (`403 LOC`), ... không bao giờ chạy trên máy Android người dùng mà chỉ phục vụ fallback khi chạy widget test desktop.
4. **Màn hình trùng lặp & dữ liệu tĩnh phình to:** `commitment_group_sheet.dart` (`602 LOC`) trùng chức năng với `CommitmentGroupScreen` (`1.204 LOC`); `diagnostic_question_bank.dart` (`2.853 LOC`) và `solo_training_question_bank.dart` (`1.373 LOC`) lặp lại hàng nghìn dòng boilerplate khởi tạo hằng số và comment lịch sử.

Kết quả mong muốn: Giảm **30–50% tổng số dòng code trong `app/lib`** (từ `62.106` dòng xuống vùng `31.053–43.474` dòng, mục tiêu `~35.000–39.000` dòng), sạch dead code, sạch comment thừa theo `/no-comments`, đẩy kiểm tra dữ liệu ra ranh giới (`fromJson`/API/MethodChannel/Form input), giữ nguyên 100% hành vi người dùng thật và xanh toàn bộ `flutter analyze`, `flutter test`, `gradlew :app:testDebugUnitTest`, `flutter build apk --release`.

## Phạm vi

- **Trong phạm vi:** `app/lib/**`, `app/pubspec.yaml` (nếu có khai báo asset thừa), `app/test/**` & `app/integration_test/**` (đồng bộ theo `/blast-radius`), `docs/00-start/01-hien-trang.md`.
- **Ngoài phạm vi:** Không đổi hợp đồng API backend (`services/api`, `services/ios_web_api`), không đổi PWA (`apps/ios-pwa`), không đổi GDScript/scene Godot (`game_godot/`) hay Kotlin native (`app/android/`).
- **Dữ liệu/role/quyền liên quan:** Giữ nguyên khóa lưu trữ `SharedPreferences`/SQLite local, hợp đồng `MethodChannel` báo thức Android (`mindclock/alarm_scheduler`, `mindclock/study_focus`, `com.mindclock.app/godot_cafe_bridge`, `mindclock/study_speech`), quyền riêng tư và xác thực Firebase/JWT.
- **Tài liệu chuẩn:** `AGENTS.md §1–§4`, `docs/00-start/01-hien-trang.md`, `docs/02-engineering/02-bao-thuc-android.md`, `https://github.com/poteto/how`.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Đo dung lượng `app/lib` trước và sau khi thực thi `Subtract Before You Add` | Tổng số dòng trong `app/lib` giảm từ `62.106` dòng xuống ít nhất **30%–50%** (`<= 43.474` dòng, không còn file unreachable từ `main.dart`) | TC-01 |
| AC-02 | Kiểm tra `/blast-radius` và biên dịch tĩnh toàn bộ project Flutter | `flutter analyze --no-pub` đạt `No issues found!`, không còn unused import, dead export, hay tham số constructor chết | TC-02 |
| AC-03 | Chạy toàn bộ luồng hành vi người dùng thật trên `app/test/` và Kotlin unit test | 100% test hành vi thật (báo thức local/15p/challenge, giải bài sáng, rèn đề 3 phần THPT, nhóm cam kết + kèo báo thức nhóm, đốt giờ Cafe + Order nước + sảnh phòng bạn bè, xoay ngang/cài đặt âm thanh Godot Cafe) chạy PASS; Kotlin `:app:testDebugUnitTest` BUILD SUCCESSFUL | TC-03 |
| AC-04 | Thực thi `/no-comments` và boundary validation | Loại bỏ comment mô tả "what"/lịch sử task thừa trong `app/lib` (chỉ giữ comment "why" cho bất biến phần cứng/OS), chuẩn hóa kiểm tra dữ liệu ở ranh giới `fromJson`/Channel/Input | TC-04 |
| AC-05 | Đóng gói sản phẩm Android thực tế | `flutter build apk --release` xuất thành công APK release sạch và cập nhật `dist/apk/mindclock-release.apk` | TC-05 |

## Hợp đồng và trường hợp biên

- **Hợp đồng Platform & API giữ nguyên 100%:** Tất cả tên `MethodChannel`, key `SharedPreferences`, endpoint REST `PersonalApiClient`, payload JSON `GodotCafeFullscreenHost` (`updateState`, `awardCoins`, `spendCoins`, `startStudySession`, `finishStudySession`, `npcSpeakVi`, ...) không thay đổi.
- **Trường hợp biên non-Android widget test cho `CafeHubScreen`:** Trên Android (`defaultTargetPlatform == TargetPlatform.android && !kIsWeb`), `CafeHubScreen` và `CafeLandscapeGameScreen` vẫn mount 100% `GodotCafeFullscreenHost`. Trên desktop `flutter test`, thay vì gánh `11.745 LOC` engine 2D Flutter cũ đã lỗi thời, `CafeHubScreen` hiển thị thanh điều khiển Cafe chuẩn + dock Đồng hồ Đốt giờ thật (`StudyFocusViewModel`) + Order nước nhanh (`GuestWorkspaceViewModel.spendCafeCoins`) + nút mở Phòng học bạn bè (`cafe-open-friend-rooms`), đảm bảo mọi luồng kinh tế Xu/Đốt giờ/Cài đặt/Phòng bạn bè vẫn kiểm thử E2E mượt mà trong ~180 dòng gọn sạch.
- **Hợp nhất Nhóm Cam Kết:** Nút mở nhóm từ `MeGuestScreen` (`me_guest_screen.dart`) chuyển thẳng sang `CommitmentGroupScreen` (cùng màn hình với `FloatingMiniPetOverlay`), xóa hẳn bản sao `commitment_group_sheet.dart` (`602 LOC`) mà người dùng còn được hưởng trọn bộ tính năng hẹn giờ báo thức nhóm và 4 trạng thái UI mới nhất.

## Quyết định/mâu thuẫn

- **Xử lý test cũ chỉ test dead code:** Các file test trong `app/test/` và `app/integration_test/` mà **chỉ** import và kiểm tra các widget/engine Flutter 2D cũ đã bị xóa khỏi sản phẩm (không một user thật nào chạm tới được) sẽ được dọn bỏ tương ứng theo `/blast-radius`; các file test hỗn hợp (vừa test báo thức/offline bank thật vừa có 1 group test `SoloArenaViewModel` chết, ví dụ `t062`) sẽ chỉ cắt group dead code và giữ nguyên 100% test báo thức/offline bank sống.
