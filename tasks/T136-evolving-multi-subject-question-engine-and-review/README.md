# T136 — Hệ Thống Ngân Hàng Đề Tiến Hóa Đa Môn THPT Theo Năm Học (`VNHSGE` Templates · Google Search Grounding Pacing/Blueprint · Engine QĐ 764 · Đào Thải Câu Dễ `ARCHIVED_EASY` · Màn Chữa Đề Chi Tiết)

- **Trạng thái:** `done`
- **Mục tiêu:** Nâng cấp toàn diện hệ thống sinh đề và quản lý ngân hàng câu hỏi đa môn THPT của MindClock để tự động tiến hóa qua từng năm học (`2026, 2027, 2028...`) và cung cấp trải nghiệm **Xem chữa đề, chỉ rõ điểm sai & hướng dẫn sửa cách làm từng bước** sau khi hoàn thành bài.
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày `05/12/2026`.
- **Chủ sở hữu/reviewer:** Backend + EdTech Curriculum + Flutter/Godot Client.
- **Phạm vi file dự kiến:**
  - `firestore.rules`, `firestore.indexes.json`, `firebase.json`
  - `services/api/app/db/models.py`, `services/api/alembic/versions/0014_evolving_question_bank_and_feedback.py`
  - `services/api/app/services/firestore_bank_store.py`
  - `scripts/ingest_vnhsge.py`, `scripts/sync_curriculum_and_blueprint.py`
  - `services/api/app/services/question_generator.py`, `services/question_generator.py`
  - `services/api/app/services/quality_feedback_loop.py`, `services/quality_feedback_loop.py`
  - `services/api/app/routes/v1.py`, `services/api/app/schemas.py`
  - `app/lib/domain/services/diagnostic_question_bank.dart`, `app/lib/ui/features/guest_shell/views/diagnostic_practice_sheet.dart`
  - `game_godot/scripts/cafe_main_controller.gd`, `game_godot/scripts/cafe_state.gd`
- **Liên quan:** Kế thừa `T133`, `T134`, `T135`.
- **Source refs đã đọc:** `AGENTS.md §2–5`, `docs/02-engineering/05-ngan-hang-cau-hoi.md`, `docs/02-engineering/06-ai-va-cham-bai.md`, `data/sources/registry.json`, `.agents/skills/vietnamese-education-copy/SKILL.md`, `firebase-firestore/SKILL.md`.
- **Quyết định kiến trúc & an toàn bản quyền:**
  1. `scripts/ingest_vnhsge.py` đọc toàn bộ 9 môn THPT từ `VNHSGE` nhưng **chuyển thể thành khuôn mẫu kiến thức tham khảo (`vnhsge_templates`)** với `neverServeVerbatim: true`, ẩn nguyên văn câu cũ/đáp án cũ và khóa `allow read, write: if false;` trên `firestore.rules` để tuyệt đối không hiển thị nguyên văn đề bên thứ ba cho người dùng (`AGENTS.md §3`).
  2. Vì dự án Firebase `mindclock` hiện chưa tạo Cloud Firestore instance (`firestore:databases:list -> []`, cần người dùng xác nhận region trước khi tạo cloud DB tính phí), `FirestoreBankStore` hỗ trợ đồng thời **Google Cloud Firestore SDK (`google.cloud.firestore`) / REST** và **SQLAlchemy Mirror (`evolving_firestore_docs` + `generated_questions_ledger`)** để toàn bộ 4 module + API + App chạy thật 100% ngay lập tức và đồng bộ lên Firestore ngay khi bật DB.
- **Điểm tiếp tục:** Bước 1 trong `plan.md`.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại (`VNHSGE` JSON format, `models.py`, `gemini_service.py`, `firebase-firestore`).
- [x] Đã xác định rõ quy tắc QĐ 764/QĐ-BGDĐT cho 4 nhóm môn và cơ chế Dual-Store Firestore + SQL.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường.
- [x] Docs chuẩn/API/schema được cập nhật.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.
