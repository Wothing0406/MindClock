# Bàn giao nhiệm vụ T151

- **Trạng thái cuối:** `done`
- **Đã làm:**
  1. **Xoá 100% từ kỹ thuật, tên AI/model & tên chuẩn trên toàn bộ UI + DB cache:** Bổ sung `sanitize_student_ui_text` & `sanitize_student_question_doc` ở tầng FastAPI (`question_generator.py`, `routes/v1.py`), `cleanPartHeaderVi` / `cleanTopicHeaderVi` ở Flutter (`diagnostic_question_bank.dart`, `diagnostic_practice_sheet.dart`, `cafe_npc_dialogue_sheet.dart`, `learning_progress_models.dart`), và `_clean_student_copy_gd` ở Godot (`cafe_main_controller.gd`, `cafe_state.gd`).
  2. **Hình minh họa trực quan (`QuestionDiagramCard`):** Tự động suy luận `diagramSpec` (`space_oxyz`, `variation_table`, `function_graph`, `wave_circuit`, `bar_chart`) vẽ bằng `CustomPainter` vector ngay dưới đề bài và xử lý triệt để tham chiếu `"như hình vẽ bên"`.
  3. **Đề đủ 3 phần `12` & `22` câu + Đua Thời Gian & Điểm Số:** Nâng `question_count` lên `le=28`, phân bổ đề 22 câu (`12 P1 + 4 P2 + 6 P3`), thêm 3 chip chọn quy mô (`3 / 12 / 22 câu`), thanh đua nhịp độ `giây/câu` trực tiếp và Bảng Đua Điểm Số & Tốc Độ Cùng Khối sau khi nộp bài.
  4. **Chuông Hẹn Giờ Học Nhóm & Chuỗi Nhóm vs Cá Nhân:** Nối `AlarmSchedulerService` vào `CommitmentGroupScreen` (`group_study_<groupId>`), thêm điểm danh bàn học + bảng đua điểm thành viên và thẻ 3 quy tắc tách bạch Chuỗi Cá Nhân vs Chuỗi Nhóm (`>= 2` thành viên điểm danh đúng giờ).
  5. **Đồng bộ 100% khung Pixel Art gỗ-kem trong Cafe Godot:** Chuyển toàn bộ bảng màu/StyleBox từ tối màu bo tròn (`#101A30`, `corner_radius = 14`) sang khung gỗ hạt dẻ & giấy kem ấm (`#F5E6CB`, `#EBD8B7`, `#FDF3E0`, `corner_radius = 2`, viền 3D `4–5px`, mực nâu đậm `#2F1B0E`) và xuất lại WebGL2 vào `app/android/app/src/main/assets/godot_cafe/`.
- **File/code/docs thay đổi:**
  - `services/api/app/schemas.py`
  - `services/api/app/services/question_generator.py`
  - `services/api/app/routes/v1.py`
  - `services/api/tests/test_t151_clean_labels_diagrams_and_22q.py`
  - `app/lib/ui/core/widgets/question_diagram_card.dart`
  - `app/lib/domain/models/learning_progress_models.dart`
  - `app/lib/domain/services/diagnostic_question_bank.dart`
  - `app/lib/ui/features/cafe/views/cafe_npc_dialogue_sheet.dart`
  - `app/lib/ui/features/guest_shell/views/diagnostic_practice_sheet.dart`
  - `app/lib/ui/features/community/views/commitment_group_screen.dart`
  - `app/test/t149_practice_transition_and_npc_tts_test.dart`
  - `app/test/t151_clean_ui_diagram_race_and_group_alarm_test.dart`
  - `game_godot/scripts/cafe_main_controller.gd`, `game_godot/scripts/cafe_state.gd`, `game_godot/scripts/npc_actor.gd`, `game_godot/scripts/peer_actor.gd`, `game_godot/scripts/player_controller.gd`, `game_godot/tests/test_cafe_headless.gd`
  - `docs/00-start/01-hien-trang.md`
  - `tasks/T151-clean-copy-pixel-ui-diagrams-exam-race-group-alarm/*`
- **Test đã chạy (`2026-12-08`, Windows 11):**
  - `pytest tests/test_t151_clean_labels_diagrams_and_22q.py tests/test_t149_vnhsge_pipeline_and_npc_tts.py tests/test_t149_challenger_regressions.py -q` → `15 passed`.
  - `python -u scripts/build_godot_cafe.py` → `GODOT_HEADLESS_TEST_PASS` + `GODOT_WEB_EXPORT_READY` (`43.37 MB`).
  - `flutter analyze --no-pub` → `0 issues`.
  - `flutter test test/t151_clean_ui_diagram_race_and_group_alarm_test.dart test/t149_practice_transition_and_npc_tts_test.dart` → `11/11 passed`.
  - `.\gradlew.bat :app:testDebugUnitTest --no-daemon` → `BUILD SUCCESSFUL`.
  - Live Docker `api-api-1`, `selfhost-api-1` & `https://api.ieltsoasis.site/v1/exams/generate-practice` (`questionCount=22`) → `22` câu đủ 3 phần, `clean=True`, `diagramSpec` hoạt động trực tiếp.
  - `flutter build apk --release` → `dist/apk/mindclock-release.apk` (`90,417,739` bytes / `86.2 MB`, SHA256 `3AA6192789F9BA3AA62FAE5ADFF2A242201FB58300DF613CAF065D6B1C17EC99`).
  - `python scripts/check_task_records.py` (`Task records OK`) & kiểm tra liên kết Markdown trên `1030` file repo (`MISSING_LINKS=0`).
- **Test chưa chạy/giới hạn:** Kiểm chứng trực quan chuông nhóm reo đồng thời trên 2 thiết bị Android vật lý.
- **Rủi ro còn lại:** Đồng bộ bảng điểm danh/đua đề nhóm realtime qua máy chủ cho nhiều thành viên ở mạng khác nhau có thể nối thêm WebSocket/REST event ở lát cắt kế tiếp nếu cần đồng bộ giây-theo-giây.
- **Điểm tiếp tục chính xác:** Cài đặt `dist/apk/mindclock-release.apk` lên điện thoại Android thật để trải nghiệm luồng Luyện đề 22 câu có hình vẽ + Đua tốc độ, Chuông hẹn giờ nhóm và Cafe Pixel Art gỗ-kem mới.
- **Git:** Nhánh `main` · Commit `9a4b4bf` (`9a4b4bf656bab179c6b865cb35fb1caa6232a424`, đã xác minh trên `origin/main`).
