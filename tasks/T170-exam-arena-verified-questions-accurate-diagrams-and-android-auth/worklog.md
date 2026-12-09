# Worklog — T170

- **2026-12-09 (Phân tích nguyên nhân gốc):**
  1. `QuestionDiagramCard.tsx` và `diagnostic_question_bank.dart` suy đoán hình minh họa từ chuỗi ghép `topicTitleVi + prompt` dẫn đến vẽ hệ trục `Oxyz` (`M(x; y; z)`) lên câu bồn nước hình trụ + hình nón.
  2. `question_generator.py` gọi 4 luồng Gemini song song với cùng chuyên đề/bối cảnh và chỉ lọc trùng văn bản tuyệt đối, đồng thời `vnhsge_dynamic_backup.py` chỉ có ít mẫu cho Phần I/II/III nên đề 12–28 câu bị lặp kịch bản; thiếu cổng chặn bài tối ưu thiếu ràng buộc (`V(h)` tuyến tính theo `h` không có cực trị) và lệch `correctIndex`.
  3. `apiClient.ts` ép mảng `stepByStepSolutionVi` qua `String(...)` tạo chuỗi `.,Bước 2:`; `AiPracticeAndTutorScreen.tsx` ép `null` ở câu Đúng/Sai thành `Boolean(null) = false` và vẫn giữ nguyên khối setup chọn môn phía trên đề.
  4. `app/lib/app.dart` vẫn đọc URL cũ `ieltsoasis.site` nếu lưu trong máy hoặc Remote Config cũ, chưa chuyển tiếp qua Firebase Auth khi bị chặn kết nối trực tiếp.

- **2026-12-09 (Sửa lỗi & Kiểm thử):**
  - Mở rộng `vnhsge_dynamic_backup.py` lên 17+ dạng bài Toán Phần I, 6 dạng Phần II, 7 dạng Phần III và đa dạng hóa Vật lí/Hóa học giải bằng thuật toán chính xác, xoay vòng không lặp khuôn trong cùng đề.
  - Thêm `compute_question_concept_signature`, `is_near_duplicate_in_batch`, `verify_and_reconcile_question_payload` và viết lại `infer_question_diagram_spec` gắn 1-1 tham số thật (`cylinder_cone`, `space_oxyz`, `space_pyramid`, `variation_table`, `harmonic_wave`, `bar_chart`) trong `question_generator.py`.
  - Cập nhật `schemas.py` (`true_false_choices: list[bool | None] | None`) và `grade_and_explain_submission` xử lý mệnh đề bỏ trống + tương đương số học `SHORT_ANSWER`.
  - Nâng cấp `AiPracticeAndTutorScreen.tsx`, `QuestionDiagramCard.tsx`, `MathText.tsx`, `mathChemFormatter.ts`, `apiClient.ts`, `styles.css`: không gian Phòng làm đề riêng toàn màn hình (`exam-arena-fullscreen`) có thanh áp lực đếm ngược, nhịp từng câu, thanh đốt giờ thật nhận Xu (tự tạm ngưng khi không thao tác > 45 giây) và ngăn kéo `Bảng câu`.
  - Cập nhật `app/lib/app.dart`, `personal_api_client.dart`, `firebase_auth_gateway.dart`, `diagnostic_question_bank.dart`, `question_diagram_card.dart` và build `dist/apk/mindclock-android.apk` (`86.7 MB`).
