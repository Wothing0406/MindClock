# Worklog — T212

- 2026-12-28: Khảo sát mã nguồn: phát hiện `services/api/app/schemas.py` (`ExamGenerateRequest`) và `question_generator.py:3152` đã hỗ trợ sẵn `matrix_id`, nhưng `services/ios_web_api` (Báo thức sáng) chưa mirror/query `exam_matrices`, còn `apps/ios-pwa` (`CafeGameScreen.tsx`) và `game_godot` chưa truyền/lấy `activeMatrix*`.
- 2026-12-28: Đã mirror read-only `ExamMatrix` & `ExamMatrixCell` trong `services/ios_web_api/app/db.py`, thêm `find_active_matrix_context()` & ưu tiên `matrix_topic_ids` trong `challenge_repository.py`, trả `activeMatrix` trong `challenge_service.py`.
- 2026-12-28: Đã thêm hiển thị nhãn `Theo ma trận:` trong `WakeChallengeScreen.tsx` + tải/truyền `activeMatrix*` qua `hostPayload` trong `CafeGameScreen.tsx`.
- 2026-12-28: Đã thêm `active_matrix_*`, `fetch_online_active_matrix()`, ưu tiên chủ đề cho bộ đề `TOAN` offline, gửi `matrixId` + `topicId` lên `/v1/exams/generate*`, và hiện nhãn ma trận gọn trên thanh môn Solo & tiêu đề câu hỏi trong `game_godot/scripts/{cafe_state.gd,cafe_main_controller.gd}`.
- 2026-12-28: Lần chạy test đầu của `test_t212_matrix_alarm_priority.py` lỗi kwargs `CommitmentGroup(invite_code=...)` → sửa thành `group_code='GRP123'` và pass.
- 2026-12-28: Export Godot WebGL2 + gzip (`index.pck.gz` `11,334,649` B), upload & rebuild `ios-web-api` + `ios-pwa` trên VPS `100.127.204.9`, smoke test nội bộ `127.0.0.1:18088` đều pass.
