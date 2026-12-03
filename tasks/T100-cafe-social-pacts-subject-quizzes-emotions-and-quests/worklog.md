# Nhật ký thực hiện và vòng sửa T100

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-03 | Khảo sát `SoloTrainingQuestionBank`, `GuestWorkspace`, `CafeHubScreen`, `StudySpaceScreen` | Thư viện câu hỏi đã có sẵn 11 môn THPT nhưng phân bố lớp chưa đều (`chemistry` 11/12 mới có 2 câu sau lần thêm đầu), chưa có Khế ước 3 luồng & Bảng nhiệm vụ Xu Cafe | Khởi tạo `T100`, viết spec + docs chuẩn, bổ sung `CafeSubjectQuizService` và `CafeEconomyState` | `TC-01` báo `chemistry Lớp 11` mới có 2/3 câu | Thêm `t100-chem11-03` & `t100-chem12-03` |
| 2 / 2026-12-03 | Chạy full suite phát hiện `study_room_modes_and_exp_test.dart` (`TC-03`) lệch vị trí cuộn `-237.3` tới `study-finish-button` | `_buildCafePactQuickCard` làm tăng `maxScrollExtent` dưới `study-start-button` khiến khi sang màn `running` vẫn giữ scroll offset sâu từ màn `draft` | Gắn `ScrollController` vào `SingleChildScrollView` của `StudySpaceScreen` và gọi `jumpTo(0)` khi bấm `study-start-button` | `flutter analyze` **0 issues**; `flutter test --no-pub -j 1`: **224/224 passed** | Hoàn tất và bàn giao `T100` |
