# Nhật ký làm việc — T137

## 05/12/2026 — Phân tích Root-Cause & Khởi tạo `T137`
- Benchmark trực tiếp `generativelanguage.googleapis.com` phát hiện `gemini-3.5-flash` bị treo `ReadTimeout (8.45s)`, trong khi `gemini-3-flash-preview` (`1.43s`) và `gemini-3.5-flash-lite` (`1.02s`) trả `HTTP 200` tức thì.
- Phát hiện 3 điểm nghẽn làm kẹt môn học & tiến độ: (1) `SubjectCatalog` tắt `hasApprovedQuestions` ở 8 môn THPT; (2) `cafe_in_game_overlays.dart` & `portal.js` dùng lại `boss-ngu-phap` cho các môn khác, còn Godot 4.3 đang ẩn `Sân Boss` riêng và chỉ hiện 4 nút môn; (3) `subject_memory_service.py` không cập nhật `SubjectMemory` cũ sang tuần mới và `morning_question_selector.dart` gán cứng `'Tính đơn điệu của hàm số'`.

## 05/12/2026 — Triển khai, Gỡ lỗi vòng lặp kiểm thử & Xác minh Trực quan
- Ủy quyền `firestore-rules-author` cập nhật `firestore.rules` khóa chặt `user_question_history` (`allow read, write: if false;`) và kiểm tra `firebase deploy --only firestore:rules --dry-run --project mindclock` (`PASS`).
- Bọc `_parse_json_object` vào `try/except` theo từng model trong `_call_gemini_for_qd764_question` và nâng `maxOutputTokens=4096` để chuỗi failover `gemini-3-flash-preview` -> `gemini-3.5-flash-lite` -> `gemini-flash-lite-latest` không đứt quãng khi một model trả `HTTP 503` hoặc JSON lỗi.
- Phát hiện qua `test_t137_100_percent_dedup_hash_and_embedding_in_user_history`: câu `TRUE_FALSE` của bộ tổng hợp tham số hóa có `contextPassageVi` độc nhất nhưng `stem` dùng chung câu dẫn tĩnh; đã nhúng tham số kịch bản thực tế vào cả `stem` để đảm bảo `15/15` stem qua 5 vòng liên tiếp độc nhất 100%.
- Khôi phục thẻ `today-confirmed-plan-card` trên `today_screen.dart` đúng happy path `AGENTS.md §1` giúp `onboarding_plan_draft_test.dart` (`TC-02..04`) đạt `100% PASS`.
- Chụp và kiểm tra 2 ảnh OpenGL 3.3 `1280x720` (`t137_01_boss_arena_9_subjects_math_oxyz.png` & `t137_02_boss_arena_switched_informatics.png`) xác nhận `Sân Boss 9 Môn THPT` hiển thị rõ nét 9 nút Boss môn học và đổi sang Boss Tin học (`anh-khoa-it`) không bị khóa ở Tiếng Anh.
