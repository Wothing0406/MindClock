# Handoff — T170

- **Trạng thái:** `done`
- **Nhánh & Commit trên GitHub:** `main` @ `46ce8c1`
- **Ngày hoàn thành:** 2026-12-09
- **Môi trường kiểm thử & triển khai:**
  - Local: Windows PowerShell 5.1 (`pytest`, `vitest`, `vite build`, `flutter analyze --no-pub`, `flutter test`, `flutter build apk --release`).
  - Production VPS: `quang@100.127.204.9` (`/home/quang/MindClock`, Docker Compose `--profile tunnel`, tên miền `https://mindclock.online`).
- **Tóm tắt thay đổi chính:**
  1. **Backend (`services/api/app/services/question_generator.py`, `vnhsge_dynamic_backup.py`, `schemas.py`):**
     - Khử trùng lặp câu hỏi theo dấu vân tay khái niệm (`compute_question_concept_signature` + Jaccard shingle) và mở rộng ngân hàng câu giải bằng thuật toán chính xác lên 30+ dạng bài Phần I/II/III.
     - Thêm cổng kiểm chứng `verify_and_reconcile_question_payload`: chặn bài tối ưu thiếu ràng buộc dữ liệu (tham số tự do chưa khóa) và tự đối chiếu `correctIndex` / `isTrue` / `shortAnswer.canonical` với lời giải từng bước.
     - Viết lại `infer_question_diagram_spec` trích xuất thông số 1-1 từ `contextPassageVi + stem` (`cylinder_cone`, `space_oxyz`, `space_pyramid`, `variation_table`, `harmonic_wave`, `bar_chart`), trả `None` khi câu hỏi không cần hình.
     - Cho phép `trueFalseChoices` nhận phần tử `None` cho mệnh đề bỏ trống (`0` điểm) và so khớp tương đương số học ở `SHORT_ANSWER` (`4`, `4,0`, `4.0`, `4 m`).
  2. **Web / iPhone PWA (`apps/ios-pwa/`):**
     - Không gian Phòng làm đề toàn màn hình (`exam-arena-fullscreen`) ẩn hoàn toàn thanh tab/chọn môn phía trên, bổ sung đồng hồ áp lực thời gian, nhịp chuẩn từng câu, thanh Đốt giờ thật nhận Xu (tự tạm ngưng khi không thao tác > 45 giây) và ngăn kéo `Bảng câu`.
     - Viết lại `QuestionDiagramCard.tsx` vẽ SVG chuẩn tham số thật, nâng cấp `MathText.tsx` + `mathChemFormatter.ts` + `apiClient.ts` hiển thị từng bước tách dòng sạch (không còn `.,Bước 2:`) và công thức `V_trụ`, `(1/3)πR²` qua KaTeX.
  3. **Android Flutter (`app/` & `dist/apk/mindclock-android.apk`):**
     - Tự động dọn URL tên miền cũ `ieltsoasis.site` khỏi `SharedPreferences` và `RemoteConfig`, cho phép fallback Firebase Auth chính thức, chuẩn hóa lời nhắn tiếng Việt đời thường và đồng bộ vẽ hình `cylinder_cone`.
- **Rủi ro / Lưu ý vận hành:**
  - Nếu trên Cloudflare Dashboard của `mindclock.online` vẫn bật công tắc **Bot Fight Mode** (`Security → Bots → Bot Fight Mode`), Cloudflare sẽ chặn kết nối HTTP trực tiếp từ ứng dụng điện thoại tới `/v1/*`; chủ tên miền tắt công tắc này trên Cloudflare Dashboard để Android đồng bộ trực tiếp mượt 100%.
- **Điểm tiếp tục chính xác:** Cài bản `https://mindclock.online/download/mindclock-android.apk` mới lên máy Android, tắt `Bot Fight Mode` trong Cloudflare Dashboard của `mindclock.online` và trải nghiệm đồng bộ thực tế trên cả iPhone PWA lẫn Android.
