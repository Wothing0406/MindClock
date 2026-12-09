# Tests T168 (AC ↔ TC)

| AC | Test Case (TC) | Lệnh kiểm tra | Kết quả |
|---|---|---|---|
| AC1 | TC1: Quét UI App/Web/Godot không còn tên ngôn ngữ lập trình, thẻ code hay chữ kỹ thuật cấm; nút bấm Web `<= 4` từ | `npx vitest run` + `pytest services/ios_web_api/tests` | **PASS** (`8/8` vitest, `6/6` pytest) |
| AC2 | TC2: Kiểm thử đồng bộ LaTeX (`căn(...)`, `log2(...)`, `⌊log₂(N)⌋`, giới hạn, phân số đa thức, công thức Hóa, đáp án chấm đề) trên Flutter, Web KaTeX và Godot | `npx vitest run` + `flutter test test/t157_flutter_full_latex_test.dart` + `python scripts/build_godot_cafe.py` | **PASS** (`All tests passed!`, `GODOT_HEADLESS_TEST_PASS`) |
| AC3 | TC3: Phòng thi chuẩn tự động khóa đọc đề đầu câu, đếm rời màn hình, chặn sao chép đề, đếm ngược tự nộp bài và 0 ô bắt nhập lý do thủ công | `npx vitest run` + `flutter test test/t149_practice_transition_and_npc_tts_test.dart` + `pytest services/api/tests/test_t149_vnhsge_pipeline_and_npc_tts.py` | **PASS** (`9/9` Flutter, `10/10` API) |
| AC4 | TC4: API & UI tự động khởi tạo đủ 5 phím tắt (`.shortcut` binary plist, `webcal://` live `.ics` feed với `VALARM`, `?action=` deep-links, manifest `shortcuts`) | `pytest services/ios_web_api/tests/test_t168_auto_shortcuts_and_clean_ui.py` + `npx vitest run` | **PASS** (`100%`) |
