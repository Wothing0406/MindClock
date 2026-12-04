# Kế hoạch thực hiện — T137

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Tạo hồ sơ `T137`; ủy quyền `firestore-rules-author` cập nhật `firestore.rules` + `firestore.indexes.json` bổ sung collection `user_question_history` (server-only) | `firestore.rules` khóa chặt `user_question_history`, cấu trúc task hợp lệ | [x] |
| 2 | Sửa root-cause model Gemini (`gemini-3-flash-preview` + failover `gemini-3.5-flash-lite`), nâng cấp `subject_memory_service.py` (tự nhảy sang Vectơ Oxyz tháng 12), bổ sung `select_60_40_topic_plan`, `validate_anti_triviality` theo `playerLevel`/`bossLevel`, chấm ảnh viết tay AI Vision và chống trùng `100%` hash/embedding trong `question_generator.py` | Live Gemini API test + `pytest` cho 60/40 pacing, Vision grading, anti-triviality & 100% dedup PASS | [x] |
| 3 | Xây dựng `boss_arena_service.py` + endpoints `/v1/bosses/roster`, `/v1/bosses/encounter` và mở khóa đủ 9+ Boss môn học THPT trên Godot 4.3 (`Sân Boss` + 9 môn), Flutter (`SubjectCatalog`, `CafePlayableRoster`, `CafeGameCatalog`, `CafePlayableCanvas`) & Web (`portal.js`) | Cả 9 môn THPT đều mở khóa Boss riêng + câu hỏi động theo `bossLevel` | [x] |
| 4 | Cập nhật `morning_question_selector.dart` (xóa cứng `'Tính đơn điệu của hàm số'`, đồng bộ tiến độ thực 9 môn) và bổ sung nút **Chụp ảnh bài giải viết tay (AI Vision chấm)** ở Phần III trong `diagnostic_practice_sheet.dart` | `flutter analyze` `0 issues`, widget tests PASS | [x] |
| 5 | Chạy kiểm thử tổng thể (`pytest`, Godot 4.3 headless + WebGL2 + ảnh OpenGL3 Sân Boss 9 Môn, `flutter test`, Gradle `:app:testDebugUnitTest`), đóng gói `dist/apk/mindclock-release.apk`, cập nhật docs và push `origin/main` | Tất cả test xanh, ảnh chụp rõ nét, commit SHA ghi vào `handoff.md` | [x] |
