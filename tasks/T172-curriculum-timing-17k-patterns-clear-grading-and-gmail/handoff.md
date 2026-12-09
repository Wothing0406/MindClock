# Handoff — T172

- **Trạng thái:** `done`
- **Ngày & Môi trường xác minh:** `2026-12-10` · Local Windows + Production VPS `quang@100.127.204.9` (`https://mindclock.online`, Docker Python 3.11 + PostgreSQL 16 + Redis 7 + Cloudflare Tunnel).
- **Thay đổi đã hoàn thành:**
  1. **Tiến độ chương trình & Bao quát đa chương (`pacingScope`: `auto` | `hk1` | `hk2` | `full_year`):**
     - Đóng gói độc lập `services/api/app/services/curriculum_catalog_service.py` (35 tuần × 11 môn × Lớp 10, 11, 12 chia rõ HK1 `W1..18` và HK2 `W19..35`, đọc `SubjectMemory` của học sinh, khóa biên tuần `<= 16` không cho tràn sang HK2, và xoay vòng đều các chương đã học).
     - Bổ sung bộ chọn **Tiến độ kiến thức** (`Theo tuần học` · `Học kì 1` · `Học kì 2` · `Tổng ôn năm`) trên cả Web (`AiPracticeAndTutorScreen.tsx`) và Android (`_AndroidExamSetupSheet`).
  2. **Kích hoạt tri thức kho 17.054 câu (`vnhsge_distilled_patterns.json`, `neverServeVerbatim=True`):**
     - Chưng cất `105` khung cấu trúc dạng bài, cụm từ khóa khái niệm, tỉ lệ hình vẽ và phân bố độ khó từ 406 đề nghiên cứu (0% văn bản đề gốc), sửa lỗi `" dan_xuat_hydrocarbon"` trong `vnhsge_blueprint_index.json`, tự động seed vào `vnhsge_templates` khi khởi động server và bơm vào Gemini cho cả 3 phần của đề (tối đa 12 slot song song).
     - Lọc kho backup `vnhsge_dynamic_backup.py` theo `allowed_topics` và khối lớp, mở rộng thêm các dạng HK1 để đề 22 câu ở HK1 không lặp câu và không rò chương HK2.
  3. **Lời giải ngắn gọn từng dòng, Cơ chế chấm rõ ràng & Dọn Dead Code:**
     - Bảo toàn `\n` xuyên suốt backend/frontend (`[^\S\n]{2,}`, auto-LaTeX theo từng dòng, `<StepExplanationList />`, `MathFormulaText` đa dòng), tách sạch `.,Bước 2:` và `a/b/c/d` (bỏ nối `' | '`).
     - Thống nhất *Luyện từng câu* (nút **Chấm câu này** ngay dưới câu, lưu điểm tức thì, giữ nháp khi chuyển câu) và *Phòng thi bấm giờ* (tự lưu nháp tự do, không khóa câu/lộ đáp án giữa giờ, chấm toàn bài khi bấm **Nộp bài**).
     - Xóa hàm chết `_synthesize_unique_parameterized_item`, tách `diagram_spec_service.py`, gộp vòng lặp fallback (-406 dòng ròng ở `question_generator.py`), xóa khối Inline Exam trùng lặp trên Web và bản vá đè cuối file `challenge_repository.py`.
  4. **Chuẩn hóa Gmail SMTP / Google OAuth & Công cụ cấu hình 1 lệnh:**
     - Hỗ trợ cả cổng `587` (`STARTTLS`) và `465` (`SMTP_SSL`), tự bỏ khoảng trắng mật khẩu ứng dụng Gmail 16 ký tự, bỏ gửi OTP thừa khi đăng nhập Google trên `ios_web_api`, đồng bộ `instantVerifyCode` ở `SettingsModal.tsx`, sửa đọc thông báo lỗi & kiểm tra mật khẩu mạnh 8+ ký tự ở `_ForgotPasswordSheet` trên Android, và thêm `scripts/configure_vps_gmail.py`.
- **Bằng chứng kiểm thử & Triển khai:**
  - Backend: `18/18` pytest passed (`test_t172`, `test_t170`, `test_t136`, `test_t137`) + Python 3.11 f-string syntax guard `CLEAN`.
  - Web PWA: `18/18` Vitest passed (`4/4` files) + `tsc -b && vite build` `CLEAN`.
  - Android Flutter: `flutter analyze --no-pub` (`No issues found!`) + `4/4` widget tests passed + `flutter build apk --release` (`dist/apk/mindclock-android.apk`, `86.9MB`).
  - Production VPS (`100.127.204.9` / `https://mindclock.online`): cả 6 container `Up (healthy)`, loopback `200` toàn bộ, smoke test trực tiếp `POST /v1/exams/generate-practice` với `pacingScope="hk1"` trả đủ 12 câu trải đều `['khao_sat_ham_so', 'mau_so_lieu_ghep_nhom', 'vecto_khong_gian_oxyz']` (0 chương HK2) và `stepByStepVi` tách 3 dòng sạch.
- **Rủi ro & Lưu ý vận hành:**
  - Trên VPS hiện tại `SMTP_USER` / `SMTP_PASSWORD` đang để trống cho tới khi chủ tài khoản tạo Mật khẩu ứng dụng Gmail 16 ký tự và chạy `python scripts/configure_vps_gmail.py`; trong thời gian chưa gắn Gmail, xác minh hộp thư vẫn cấp mã 6 số tạm (`instantVerifyCode`) để không chặn học sinh dùng thử, còn đặt lại mật khẩu sẽ báo rõ cần gắn hộp thư gửi mã.
- **Nhánh & Commit GitHub:** Nhánh `main` (đồng bộ `origin/main` ngay trong commit `T172`).
- **Điểm tiếp tục chính xác:** Người dùng tạo Mật khẩu ứng dụng 16 ký tự tại `https://myaccount.google.com/apppasswords` và chạy 1 lệnh `python scripts/configure_vps_gmail.py --gmail <dia_chi_gmail> --app-password "<16_ky_tu>" --vps-password "123"` để bật gửi mail thật tự động trên `mindclock.online`.
