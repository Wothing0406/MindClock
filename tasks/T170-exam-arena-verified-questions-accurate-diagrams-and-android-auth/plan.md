# Plan — T170

1. **Lát 1 — Backend (`services/api/`):**
   - Nâng cấp `question_generator.py` & `vnhsge_dynamic_backup.py`:
     - Bộ lọc trùng dấu vân tay khái niệm (`_stem_concept_signature` + Jaccard shingle) trong toàn bộ đề & lịch sử người dùng.
     - Phân bổ tiểu mục/kịch bản riêng biệt cho từng slot trước khi gọi Gemini song song; mở rộng kho câu tính toán chính xác đa chương (>= 16 dạng bài Toán/Lý/Hóa/Sinh/Anh/XH).
     - Cổng `verify_and_reconcile_question_payload`: chặn bài tối ưu thiếu ràng buộc số liệu/tham số tự do, tự đối chiếu & chỉnh/loại câu lệch `correctIndex` so với lời giải.
     - Viết lại `infer_question_diagram_spec` trích xuất tham số thật từ `stem`/`contextPassageVi` (`cylinder_cone`, `space_oxyz`, `space_pyramid`, `variation_table`, `harmonic_wave`, `bar_chart`), trả `None` cho câu không cần hình.
     - Cải thiện `grade_and_explain_submission` & schema `ExamQuestionSubmissionItem` cho phép `trueFalseChoices: list[bool | None]` và so khớp số học `SHORT_ANSWER`.
2. **Lát 2 — Web / iPhone PWA (`apps/ios-pwa/`):**
   - Viết lại `QuestionDiagramCard.tsx`: chỉ vẽ từ `diagramSpec` đã xác thực kèm thông số thật của bài (hỗ trợ `cylinder_cone`, `space_oxyz`, `space_pyramid`, `variation_table`, `function_graph`, `harmonic_wave`, `bar_chart`).
   - Sửa `apiClient.ts` & `types.ts`: truyền nguyên vẹn `diagramSpec`, nối `stepByStepVi` bằng `\n`, chuẩn hóa biểu thức Toán kiểu `V_trụ` / `(1/3)πR²`, gửi `trueFalseChoices` giữ `null` cho câu bỏ trống.
   - Nâng cấp `AiPracticeAndTutorScreen.tsx` & `styles.css`: chế độ Phòng làm bài riêng toàn màn hình (`exam-arena-fullscreen`) ẩn sạch khối setup phía trên, thêm thanh áp lực thời gian + nhịp mỗi câu + thanh đốt giờ thật tiến tới mốc Xu + ngăn kéo `Bảng câu`.
3. **Lát 3 — Android Flutter (`app/`):**
   - Sửa `app.dart`, `personal_api_client.dart`, `firebase_auth_gateway.dart`: tự động dọn URL cũ `ieltsoasis.site`, bổ sung fallback xác thực tài khoản chính thức và thông báo lỗi tiếng Việt đời thường.
   - Sửa `diagnostic_question_bank.dart` & `question_diagram_card.dart`: bỏ đoán hình theo tên chuyên đề, hỗ trợ vẽ `cylinder_cone` và chỉ hiển thị hình khi `diagramSpec` khớp đề.
4. **Lát 4 — Kiểm thử, đóng gói APK, deploy VPS & push GitHub:**
   - Chạy `pytest`, `vitest`, `npm run build`, `flutter analyze`, `flutter test`, `flutter build apk --release` -> `dist/apk/mindclock-android.apk`.
   - Deploy lên `quang@100.127.204.9` (`https://mindclock.online`), kiểm tra health/endpoints và push commit `T170` lên `origin/main`.
