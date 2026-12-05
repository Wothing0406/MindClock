# Kế hoạch thực hiện T146

## Điểm bắt đầu

- Branch `main` tại `4f13c61` (`T145` hoàn tất), Docker `api-api-1` đang chạy, Godot 4.3 headless test pass.

## Các bước nhỏ

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Đồng bộ AI 1 lần/ngày + bỏ nhãn Nhận biết/Vận dụng, random hóa câu hỏi (`subject_memory_service.py` fallback, `question_generator.py`, `morning_deck_service.py`, `gemini_service.py`, `v1.py`, `pytest`) | `pytest` xanh 37/37 test `T1xx` | [x] |
| 2 | Xây Stardew HUD + Hotbar đáy + Tự đóng bảng Solo + NPC Kiểm tra Nghỉ/Tạm dừng (`cafe_main_controller.gd`, `npc_actor.gd`, `cafe_state.gd`) | Vào Solo chạy clock ẩn panel, bấm Nghỉ/Tạm dừng có NPC áp sát + phạt Xu/Làm phiền | [x] |
| 3 | Sửa tư thế ngồi, dời vị trí đồng hồ/ly nước/NameTag & Floating Joystick (`cafe_main_controller.gd`, `player_controller.gd`, `test_cafe_headless.gd`) | Test headless & ảnh OpenGL 3.3 pass toàn bộ `AC-01..AC-05` | [x] |
| 4 | Xuất lại WebGL2 Godot + kiểm tra `flutter analyze/test` + viết `content-matrix-2026-12-05.md` + rebuild Docker API & Release APK + push GitHub | `check_docs_links.py`, `check_task_records.py`, Docker, APK & push thành công | [x] |

## Rủi ro và đường lui

- **Xung đột assertion cũ:** Đã cập nhật `test_gemini_regen_and_grading.py` theo prompt mới không còn nhãn Bloom và sửa `test_cafe_headless.gd` dùng `practiced_before + 3`.
- **Test cũ Flutter `t133_error_diagnosis_and_mastery_ledger_test.dart`:** Failed pre-existing từ sau `T142` (`quên trừ 2 lần tọa độ gốc A` đã đổi sang đề động), không phải hồi quy của `T146`; `72/73` ca còn lại trong `t1xx` + `study_focus_local_test` đều xanh.
