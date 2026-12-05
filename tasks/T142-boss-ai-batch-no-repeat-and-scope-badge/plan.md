# Kế hoạch thực hiện — T142

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Rà soát backend `v1.py`, `schemas.py`, `question_generator.py`, `boss_arena_service.py`, Flutter `cafe_in_game_overlays.dart`, `cafe_playable_canvas.dart` và Godot `cafe_state.gd`, `cafe_main_controller.gd` | Xác định đủ các điểm lặp `% 2` và cơ chế fetch batch API | [x] |
| 2 | Backend (`schemas.py`, `question_generator.py`, `boss_arena_service.py`, `v1.py`): hỗ trợ `questionCount=10`, `excludeQuestionIds`, `mcqOnly`, `scopeBadgeVi`, sinh nhanh batch 10 câu AI + VNHSGE không trùng | API `/v1/exams/generate-practice` & `/v1/bosses/encounter` trả 10 câu distinct kèm `scopeBadgeVi` | [x] |
| 3 | Flutter (`app/lib/domain/cafe/boss_question_pool.dart`, `cafe_in_game_overlays.dart`, `cafe_playable_canvas.dart`): xóa mảng 2 câu lặp, cài đặt `askedQuestionIds`, prefetch batch 10 khi `< 3` câu, hiển thị badge phạm vi trên header Boss, nút chọn nhanh môn trước khi vào trận | Bấm qua 5+ câu liên tiếp 0 câu lặp lại; có badge phạm vi; có chọn môn trước khi vào trận | [x] |
| 4 | Godot (`cafe_state.gd`, `cafe_main_controller.gd`, `test_cafe_headless.gd`): `asked_question_ids`, fetch batch 10 + prefetch khi `< 3`, `_lbl_live_boss_scope` trên header Boss, thanh chọn nhanh 9 môn trong `raid_lobby_modal` | `GODOT_HEADLESS_TEST_PASS` + WebGL2 export + test batch/no-repeat & scope badge | [x] |
| 5 | Viết & chạy `pytest`, `flutter analyze`, `flutter test` (`t142` + regression), rebuild Docker `api-api-1`, đóng hồ sơ `T142` & push `origin/main` (APK nối tiếp build chung tại `T143` theo yêu cầu tái cấu trúc màu ngay sau `T142`) | Toàn bộ test xanh, live API `/v1/exams/generate-practice` trả batch 10 AI thật | [x] |
