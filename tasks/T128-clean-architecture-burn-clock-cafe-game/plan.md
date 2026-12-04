# Plan T128

1. [x] Khảo sát toàn bộ callers của `StudySpaceScreen` & `ArenaScreen` và API của `StudyFocusViewModel` + `GuestWorkspaceViewModel`.
2. [x] Xóa 7 file UI cũ trùng lặp (`study_space_screen.dart`, `arena_screen.dart`, `arena_stage_widget.dart`, `arena_lobby_panel.dart`, `arena_pvp_lobby.dart`, `arena_sprite_stage.dart`, `arena_skill_hand.dart`, tổng ~7.820 dòng), gỡ nhánh `_GuestFlowStage.studySpace` & `_GuestFlowStage.arena` khỏi `MindClockShellScreen`, đổi nhãn 3 tab thành `Báo thức` · `Game Cafe` · `Hồ sơ`.
3. [x] Viết lại gọn `CafeHubScreen`, `CafePlayableStageCard` & `CafeLandscapeGameScreen` xoay quanh 1 `StudyFocusViewModel` thật duy nhất (Đặt giờ ngồi bàn đốt đồng hồ -> nhận Xu -> gọi nước Barista / vượt ải Boss; bỏ 14 chip chữ NPC & D-pad chữ thô).
4. [x] Dọn 9 file test widget cũ chỉ test màn đã xóa, cập nhật 13 file test tích hợp/domain và viết mới `t128_burn_clock_cafe_game_loop_test.dart`, đạt `flutter analyze --no-pub` 0 lỗi & 16 bộ `flutter test --no-pub` xanh 100% (gồm `320dp` phóng chữ `200%`).
5. [x] Kết xuất bộ 8 ảnh PNG độ phân giải cao (`390×844` dọc & `844×390` ngang `16:9`), tự soi trực quan 2 vòng để sửa triệt để thanh khu vực 1 hàng, lọc nhãn NPC chống chồng đè, đặt nhân vật ngồi đúng ghế bàn học/vòng ma pháp Boss và gắn vào artifact `t128_visual_verification.md`.
6. [x] Hoàn tất đóng gói `app-release.apk`, chạy `check_docs_links.py` & `check_task_records.py`, cập nhật `01-hien-trang.md` & `handoff.md`, commit & push `origin/main`.
