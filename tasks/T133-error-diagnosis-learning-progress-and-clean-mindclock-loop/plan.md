# Kế hoạch thực hiện — T133

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Lưu mốc `T132` (`14d118e`) và khởi tạo đầy đủ hồ sơ `T133` | `check_task_records.py` PASS | [x] |
| 2 | Xây dựng `morning_deck_service.py` (Hybrid Archetype + Exact Python Solver 4 bậc độ khó tăng dần + SHA256 chống lặp câu + AI stem polisher khóa số liệu), bổ sung `/v1/learning/record-attempt`, `/v1/learning/summary`, `/v1/learning/morning-deck/prepare`, `/v1/learning/morning-deck` & nối vào `/v1/challenges/next` | `pytest services/api/tests/test_t1*.py` (`17 passed`) | [x] |
| 3 | Tạo `learning_progress_models.dart`, `diagnostic_question_bank.dart`, `diagnostic_practice_sheet.dart`; tích hợp thẻ `Rèn luyện & Sửa lỗi hôm nay` (`TodayScreen`), chẩn đoán lỗi sai (`MorningQuestionPopupModal`) và bảng `Đã học được gì & Sổ tay Lỗi sai` (`MeGuestScreen`, `+5 Xu` khi tự sửa lỗi) | `flutter analyze --no-pub` `0 issues` + `flutter test` `17/17 PASS` | [x] |
| 4 | Tái thiết kế `game_godot/scripts/{cafe_state.gd,cafe_main_controller.gd,npc_actor.gd}`: nâng cỡ chữ `17–26px`, gỡ sạch các nút đồng hồ trùng lặp, thêm nút `Quầy Nước` 1 chạm, dựng `Phòng Tập Trung` với Đồng hồ Pixel & ly nước trên bàn + vòng lặp 3 bước và `Thách Đấu Nhóm` giải đề thi đua | `python scripts/build_godot_cafe.py` (`GODOT_HEADLESS_TEST_PASS`, WebGL2 `43.10 MB`) | [x] |
| 5 | Chụp ảnh OpenGL thực tế (`t133_01..04.png`) kiểm chứng 2 vòng, đóng gói `dist/apk/mindclock-release.apk`, chạy `check_docs_links.py` & `check_task_records.py`, commit & push `origin/main` | Toàn bộ test xanh, APK mới xuất chuẩn, push `origin/main` thành công | [x] |
