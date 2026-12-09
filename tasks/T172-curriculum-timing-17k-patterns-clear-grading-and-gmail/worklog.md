# Worklog — T172

- **2026-12-10 (Khảo sát & Phân tích gốc rễ):**
  1. Container Docker không chứa `scripts/` nên ma trận phân phối chương trình rơi vào rỗng; `select_60_40_topic_plan` trộn chương HK2 vào `studied_pool` và `slot_directives_pool` ép 6 dạng Toán 12 cho mọi môn/khối.
  2. Kho 17.054 câu chưa được nạp vào `vnhsge_templates` trên production (`refs = []`), `vnhsge_blueprint_index.json` bị lỗi khoảng trắng `" dan_xuat_hydrocarbon"` và dồn trọng số vào `rules[0]`.
  3. `re.sub(r'\s{2,}', ' ', ...)` và regex auto-LaTeX nuốt `\n`, `apiClient.ts` bỏ qua mảng `stepByStepSolutionVi`, còn `whereWentWrongVi` nối 4 mệnh đề bằng `' | '` trên cùng 1 dòng.
  4. Web có 2 khối UI phòng đề trùng lặp; Android xóa nháp khi chuyển câu và khóa cứng/lộ đáp án giữa giờ thi bấm giờ.
  5. Gmail SMTP chưa bỏ khoảng trắng Mật khẩu ứng dụng 16 ký tự, chưa hỗ trợ cổng `465 SSL`, Google Sign-In trên `ios_web_api` gửi OTP thừa, `SettingsModal.tsx` thiếu `instantVerifyCode`, và `_ForgotPasswordSheet` trên Android đọc sai JSON lỗi từ backend.
- **2026-12-10 (Triển khai & Kiểm thử Lát 1–4):**
  - Tạo `curriculum_catalog_service.py`, `diagram_spec_service.py`, `vnhsge_distilled_patterns.json` (`105` khung dạng bài không nguyên văn) và cập nhật `vnhsge_blueprint_index.json`, `vnhsge_corpus_analyzer.py`, `vnhsge_dynamic_backup.py`, `question_generator.py` (-406 dòng ròng).
  - Cập nhật Web (`mathChemFormatter.ts`, `MathText.tsx`, `apiClient.ts`, `AiPracticeAndTutorScreen.tsx`, `SettingsModal.tsx`) và Android (`math_formula_text.dart`, `diagnostic_question_bank.dart`, `diagnostic_practice_sheet.dart`, `auth_screen.dart`).
  - Chuẩn hóa Gmail SMTP & Google OAuth ở cả `services/api` và `services/ios_web_api`, tạo công cụ `scripts/configure_vps_gmail.py`.
  - Mở rộng bộ khung backup HK1 Toán 12 và tham số hóa toàn bộ `stem` Đúng/Sai & Trả lời ngắn để đề 22 câu ở HK1 không trùng câu nào và không rò chương HK2.
  - Đạt toàn bộ kiểm thử: `18/18` pytest Backend + kiểm tra cú pháp Python 3.11, `18/18` Vitest + `vite build`, `flutter analyze` (0 issues) + `4/4` Flutter widget test.
