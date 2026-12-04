# Bàn giao nhiệm vụ — T133

- **Trạng thái cuối:** `done`
- **Commit & Nhánh từ xa:** `2d0c079` trên `origin/main` (đã xác minh push GitHub thành công).
- **Tóm tắt thay đổi:**
  1. **Backend FastAPI (`morning_deck_service.py`, `schemas.py`, `routes/v1.py`):** Xây dựng engine sinh Bộ Đề Sáng Hybrid (`POST /v1/learning/morning-deck/prepare`, `GET /v1/learning/morning-deck`) kết hợp khung Archetype chuyên đề THPT đội biên soạn + **Exact Python Solver** tính đáp án chính xác 100% + 3 phương án nhiễu gắn đúng bẫy sai thực tế + khóa số liệu khi AI diễn đạt (`maybe_polish_stem_with_gemini`) + khử trùng lặp `SHA256 content_hash` và tự động nâng dần **Bậc 1 Nhận biết → Bậc 4 Vận dụng cao** theo chuỗi sáng & mastery (0% copy nguyên văn corpus bên thứ ba chưa duyệt bản quyền). Bổ sung `POST /v1/learning/record-attempt` & `GET /v1/learning/summary`.
  2. **Flutter App (`learning_progress_models.dart`, `diagnostic_question_bank.dart`, `diagnostic_practice_sheet.dart`, `today_screen.dart`, `me_guest_screen.dart`, `morning_question_popup_dialog.dart`, `godot_cafe_fullscreen_host.dart`):** Lưu bền vững Sổ tay Lỗi sai & Chuyên đề đã học, thưởng `+5 Xu` khi tự sửa lỗi sai, hiển thị rõ `Câu đã rèn luyện` · `Độ chính xác %` · `Phút tập trung MindClock` · `Lỗi sai đã khắc phục` · `Chuyên đề đã học` trên `MeGuestScreen`.
  3. **Godot 4.3 Engine (`cafe_main_controller.gd`, `cafe_state.gd`, `npc_actor.gd`, `test_cafe_headless.gd`):** Nâng cỡ chữ `17–26px`, gỡ bỏ 5 nút đồng hồ trùng lặp, thêm `Quầy Nước` 1 chạm trên thanh đầu màn, chuẩn hóa `Sảnh Quán` · `Phòng Tập Trung` (Đồng hồ Pixel & ly nước trên mặt bàn gỗ + đếm ngược `34px` + quy trình 3 bước) · `Thách Đấu Nhóm`.
- **Kiểm thử & Môi trường (`04/12/2026`, Windows 11):**
  - `pytest services/api/tests/test_t1*.py`: **`17 passed`**
  - `flutter analyze --no-pub`: **`0 issues`**
  - `flutter test --no-pub --concurrency=1` (8 suites `t133`, `t132`, `t131`, `t130`, `t129`, `t128`, `t100`, `t096`): **`17/17 PASS`**
  - `python scripts/build_godot_cafe.py`: **`GODOT_HEADLESS_TEST_PASS coins=40 practiced=3`**, WebGL2 `43.10 MB` + 4 ảnh OpenGL `t133_01..04.png`
  - `dist/apk/mindclock-release.apk`: `88,043,732` bytes (`84.0 MB`), SHA256 `B1C5C2575C7E9377C87A2CF51C0D26450CD2A7C862C0F5AE13AE0C741D070709`
  - `python scripts/check_docs_links.py` & `python scripts/check_task_records.py`: **`PASS`**
- **Rủi ro & Giới hạn trung thực:**
  - Cần `git pull` & rebuild Docker container trên VPS `api.ieltsoasis.site` để kích hoạt các endpoint mới `/v1/learning/*`, và cài APK lên điện thoại Android thật để kiểm thử thực địa cuối cùng.
- **Điểm tiếp tục chính xác:** Pull code mới trên VPS `api.ieltsoasis.site`, restart dịch vụ FastAPI và nghiệm thu APK `B1C5C257...` trên thiết bị Android thật.
