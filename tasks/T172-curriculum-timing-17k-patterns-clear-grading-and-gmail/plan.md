# Plan — T172

- [x] **Lát 1 — Backend Curriculum Timing, Distilled 17k Patterns & Deadcode Subtraction:**
  - Chưng cất `vnhsge_distilled_patterns.json` (`105` khung dạng bài không sao chép đề gốc) và `vnhsge_blueprint_index.json` (`17.024` mục, sửa `" dan_xuat_hydrocarbon"` & cân bằng tỉ trọng chương).
  - Tạo `curriculum_catalog_service.py` (ma trận 35 tuần × 11 môn × Lớp 10/11/12 chia rõ HK1/HK2, đọc `SubjectMemory` + `pacingScope`: `auto` | `hk1` | `hk2` | `full_year`) và tách `diagram_spec_service.py` khỏi `question_generator.py`.
  - Xóa hàm chết `_synthesize_unique_parameterized_item`, gộp fallback loop, bỏ `slot_directives_pool` Toán 12 cứng, nâng sinh đề Gemini cho cả 3 phần (tối đa 12 slot song song) và tách `stepByStepVi` từng dòng súc tích, bảo toàn `\n`.
- [x] **Lát 2 — Web & Android Multi-line Concise Solutions, Unified Grading UX & Dead UI Removal:**
  - Sửa `mathChemFormatter.ts`, `MathText.tsx` (`<StepExplanationList />`), `apiClient.ts`, `math_formula_text.dart`, `diagnostic_question_bank.dart`: giữ nguyên `\n` và mảng `stepByStepSolutionVi`, tách rõ `.,Bước 2:` / `a) b) c) d)` thành từng dòng riêng.
  - Thống nhất cơ chế chấm trên Web (`AiPracticeAndTutorScreen.tsx`, xóa khối Inline Exam trùng lặp) và Android (`diagnostic_practice_sheet.dart`): thêm chọn `Tiến độ kiến thức`, nút **Chấm câu này** ngay dưới câu ở *Luyện từng câu* (giữ nháp khi chuyển câu), tự lưu nháp không khóa câu/lộ đáp án sớm ở *Phòng thi bấm giờ*.
- [x] **Lát 3 — Gmail SMTP / Google OAuth Hardening & VPS Config Helper:**
  - Chuẩn hóa gửi mã 6 số Gmail (`587 STARTTLS` & `465 SSL`, tự gọt khoảng trắng mật khẩu ứng dụng 16 ký tự, log cảnh báo an toàn) trong `services/api/app/routes/auth.py` và `services/ios_web_api/app/services/auth_service.py`; bỏ gửi mã OTP thừa khi đăng nhập Google; sửa `SettingsModal.tsx` (`instantVerifyCode`) và `_ForgotPasswordSheet` trên Android (`auth_screen.dart`); thêm script `scripts/configure_vps_gmail.py`.
- [x] **Lát 4 — Full Automated Tests (Backend `18/18`, Web `18/18` + `vite build`, Flutter `4/4` + `analyze`), APK Release Build, VPS Deploy & Git Push.**
