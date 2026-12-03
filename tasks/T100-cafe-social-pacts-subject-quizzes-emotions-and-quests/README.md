# T100 — Khế ước Vui, Quỹ Trà Sữa, Đề Đúng Môn/Lớp, Cảm xúc Nhân vật & Bảng Nhiệm Vụ

- **Trạng thái:** `done`
- **Mục tiêu:** Triển khai đầy đủ lát cắt dọc cơ chế Quán Cafe 2D xã hội: đề ngắn & cầu cứu 5p đúng **môn học + lớp THPT (10/11/12)**, 3 luồng **Khế ước Vui & Quỹ Trà Sữa ("Gánh đồng đội >= 80%")**, **8 cảm xúc nhân vật** kèm thoại pixel `<= 44` ký tự/dòng, **Bảng Nhiệm Vụ & cơ chế kiếm Xu Cafe** từ Dậy đúng giờ + Chăm vào phòng học, cùng bài content hoàn chỉnh *"Học Nhóm × Contrarian"*.
- **Nguồn yêu cầu:** Yêu cầu trực tiếp của người dùng (03/12/2026): triển khai ý tưởng *Học Nhóm × Contrarian*, nội dung đúng môn học & trình độ, cảm xúc nhân vật, cơ chế kiếm tiền (Dậy đúng giờ, chăm vào phòng học, Bảng nhiệm vụ).
- **Chủ sở hữu/reviewer:** MindClock Team
- **Phạm vi file dự kiến:**
  - `docs/01-product/12-khe-uoc-vui-va-bang-nhiem-vu-cafe.md`
  - `docs/00-start/01-hien-trang.md`
  - `app/lib/domain/models/cafe_pact_quest_models.dart`
  - `app/lib/domain/services/cafe_subject_quiz_service.dart`
  - `app/lib/domain/models/guest_workspace.dart`
  - `app/lib/ui/features/guest_shell/view_models/guest_workspace_view_model.dart`
  - `app/lib/ui/features/guest_shell/views/mindclock_shell_screen.dart`
  - `app/lib/ui/features/guest_shell/views/me_guest_screen.dart`
  - `app/lib/ui/features/cafe/views/cafe_hub_screen.dart`
  - `app/lib/ui/features/cafe/views/cafe_quest_and_pact_sheet.dart`
  - `app/lib/ui/features/study_focus/views/study_space_screen.dart`
  - `app/test/t100_cafe_quests_pacts_and_subject_quiz_test.dart`
- **Liên quan:** `T097`, `T098`, `T099`.
- **Source refs đã đọc:** `AGENTS.md §§1–5`, `docs/01-product/08-phong-hoc-ai-va-ban-be.md`, `app/lib/domain/game/solo_training_question_bank.dart`, `app/lib/domain/models/subject_catalog.dart`, `app/lib/domain/models/guest_workspace.dart`, `app/lib/ui/features/cafe/views/cafe_hub_screen.dart`, `app/lib/ui/features/study_focus/views/study_space_screen.dart`.
- **Điểm tiếp tục:** Kiểm tra kết nối remote sync khi cần đưa bảng Xu Cafe & Quỹ Trà Sữa lên PostgreSQL backend ở task tiếp theo.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại.
- [x] Đã xác định mâu thuẫn/điểm chưa rõ và cập nhật hoặc ghi quyết định.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt hoặc ghi rõ phần chưa đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường; test không chạy có lý do.
- [x] Docs chuẩn/API/schema được cập nhật nếu hành vi thay đổi.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.
