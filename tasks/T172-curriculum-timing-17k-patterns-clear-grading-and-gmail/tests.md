# Tests — T172

| AC | Test Case | File kiểm thử | Kết quả |
| --- | --- | --- | --- |
| AC1 | Lọc đúng chương HK1/HK2/Theo tuần học (`pacingScope`) ở tuần 14–15, không rò Tích phân/Bayes/Hạt nhân sang HK1 và không rò Oxyz Lớp 12 sang Lớp 10 hoặc Lịch sử | `services/api/tests/test_t172_curriculum_17k_grading_and_gmail.py` | **PASSED** (`2026-12-10`, Python `.venv` Windows) |
| AC2 | Tự động nạp `105` khung dạng bài không sao chép đề gốc (`neverServeVerbatim=True`) từ `vnhsge_distilled_patterns.json` vào `vnhsge_templates`, sửa khóa `"dan_xuat_hydrocarbon"`, đề 22 câu không lặp câu | `services/api/tests/test_t172_curriculum_17k_grading_and_gmail.py`, `services/api/tests/test_t170_verified_exam_and_diagrams.py`, `services/api/tests/test_t137_live_boss_pacing_vision_dedup.py` | **PASSED** (`18/18` pytest) |
| AC3 | Lời giải tách từng dòng (không nuốt `\n`, tách sạch `.,Bước 2:` và `a/b/c/d`), *Luyện từng câu* có nút **Chấm câu này** ngay dưới câu, chọn `Học kì 1`, mọi nút `<= 4` từ, `MathFormulaText` tách `Column` nhiều dòng | `apps/ios-pwa/src/__tests__/t170ExamArenaAndDiagrams.test.tsx`, `app/test/t170_android_auth_and_diagram_parity_test.dart` | **PASSED** (`18/18` Vitest + `tsc && vite build`; `4/4` Flutter widget tests + `flutter analyze` 0 issues) |
| AC4 | Gmail SMTP tự bỏ khoảng trắng mật khẩu ứng dụng 16 ký tự, hỗ trợ cả cổng `465` (`SMTP_SSL`) và `587` (`STARTTLS`), tương thích cú pháp Python 3.11 trên Docker | `services/api/tests/test_t172_curriculum_17k_grading_and_gmail.py` + AST/f-string guard | **PASSED** |
