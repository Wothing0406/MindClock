# Kế hoạch thực hiện T100

## Điểm bắt đầu

- Đã có `SoloTrainingQuestionBank`, `GuestWorkspace`, `CafeHubScreen`, `StudySpaceScreen`.
- Môi trường kiểm tra: Windows, `flutter analyze --no-pub`, `flutter test --no-pub -j 1`, `python scripts/check_docs_links.py`, `python scripts/check_task_records.py`.

## Các bước nhỏ

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Tạo hồ sơ task `T100` & tài liệu chuẩn `docs/01-product/12-khe-uoc-vui-va-bang-nhiem-vu-cafe.md` (gồm chiến dịch *Học Nhóm × Contrarian*) | Spec/plan/tests/docs liên kết hợp lệ | [x] |
| 2 | Tạo `cafe_pact_quest_models.dart`, `cafe_subject_quiz_service.dart`, cập nhật `GuestWorkspace` + `GuestWorkspaceViewModel` | Logic đúng môn/lớp, 3 luồng Khế ước, 8 cảm xúc, Xu & Quest idempotent | [x] |
| 3 | Xây `cafe_quest_and_pact_sheet.dart` và gắn vào `CafeHubScreen`, `StudySpaceScreen`, `MeGuestScreen`, `MindClockShellScreen` | Tương tác mượt 320dp, có cảm xúc, Bảng nhiệm vụ & Khế ước | [x] |
| 4 | Viết `t100_cafe_quests_pacts_and_subject_quiz_test.dart`, chạy full `flutter analyze`, `flutter test`, `check_docs_links.py`, `check_task_records.py`, cập nhật `01-hien-trang.md` & `handoff.md` | Toàn bộ AC/TC pass (`224/224`), không lỗi link/analyze | [x] |
| 5 | Stage đúng file `T100`, rà secret/diff, commit & push `origin/main` và ghi SHA vào `handoff.md` | SHA khớp `origin/main` | [x] |

## Rủi ro và đường lui

- Rủi ro gây mệt mỏi nếu NPC càm ràm liên tục: giới hạn cứng tối đa 3 câu xoay vòng trong giờ nghỉ, cho phép tắt khế ước hoặc trả `3 Xu` bánh sừng bò bất kỳ lúc nào.
- Rủi ro trùng thưởng XP/Xu khi user mở lại dialog: dùng khóa idempotency theo `dateKey` (`wake:<date>`, `study:<date>:<sessionId>`, `quest:<date|week>:<id>`).
