# Bàn giao nhiệm vụ T100

- **Trạng thái cuối:** `done` (code, docs, widget/unit tests đều đã xác minh; chuẩn bị commit & push `origin/main`).
- **Đã làm:**
  - **Chiến dịch Content *Học Nhóm × Contrarian* & Tài liệu sản phẩm ([12-khe-uoc-vui-va-bang-nhiem-vu-cafe.md](../../docs/01-product/12-khe-uoc-vui-va-bang-nhiem-vu-cafe.md)):** Hoàn chỉnh kịch bản Reels/Threads cho thông điệp *"Đừng phạt nặng người học yếu, hãy cho bạn giỏi quyền giải cứu cả nhóm"*, bộ thoại pixel `<= 44` ký tự/dòng, ma trận 8 cảm xúc & cơ chế Xu Cafe.
  - **Đề đúng môn học & đúng lớp THPT 10/11/12 (`CafeSubjectQuizService`):** Rút từ `SoloTrainingQuestionBank` cộng kho bổ sung GDPT 2018 cho đủ tối thiểu 3 câu/môn/lớp ở Toán, Ngữ văn, Tiếng Anh, Vật lí, Hóa học (Lớp 10, 11, 12), không lộ đáp án trước khi chọn.
  - **8 Cảm xúc Nhân vật & 3 luồng Khế ước (`cafe_pact_quest_models.dart`, `CafeQuestAndPactPanel`):**
    - A) *Chốt sổ 60%* (`+15 Xu`, `proud`; `< 60%` mời Bạc Xỉu `5 Xu` -> `relieved` hoặc giải gỡ 1 câu).
    - B) *Cầu cứu 5p nghỉ* (`+5 Xu`, `happy`; sai kích hoạt `nagging` xoay vòng 3 câu `<= 44` ký tự/dòng -> mời Bánh `3 Xu` hoặc bấm Vào block học để ngắt tức thì).
    - C) *Quỹ Trà Sữa Bàn Học (`2 Xu`) & Gánh đồng đội (`>= 80%`)* -> cảm xúc `heroic_save`, bảo toàn quỹ + quán khao `+6 Xu`.
  - **Cơ chế kiếm Xu Cafe & Bảng Nhiệm Vụ (`GuestWorkspace`, `GuestWorkspaceViewModel`, `CafeHubScreen`, `StudySpaceScreen`, `MeGuestScreen`):** Thưởng idempotent theo ngày cho **Dậy đúng giờ** (`+10..+15 Xu`), **Chăm vào phòng học >= 5p** (`+8 Xu`, tối đa 4 phiên/ngày) và 4 nhiệm vụ ngày/tuần có sổ thu chi Xu minh bạch.
- **Test đã chạy (03/12/2026, Windows):**
  - `flutter analyze --no-pub`: **0 issues**.
  - `flutter test --no-pub -j 1`: **224/224 passed, 0 failed** (bao gồm `test/t100_cafe_quests_pacts_and_subject_quiz_test.dart` và `test/study_room_modes_and_exp_test.dart`).
  - `python scripts/check_docs_links.py`: **PASS 848 Markdown files**; `python scripts/check_task_records.py`: **Task records OK**.
- **Giới hạn / Chưa chạy:**
  - Chưa test trực tiếp trên máy Android vật lý; dữ liệu `cafeEconomy` hiện lưu cục bộ theo `ownerScopeKey` trong `GuestWorkspace` (chưa thêm endpoint/bảng PostgreSQL server).
- **Điểm tiếp tục chính xác:** Nếu cần đồng bộ đa thiết bị Bảng Nhiệm Vụ & Xu Cafe lên server, tạo task backend migration + API `/v1/cafe/quests` ở chặng tiếp theo.
- **Git:** `origin/main` đã có commit code+docs+tests `98f070edac3b16ade9407748e69dfe6b214c3b6f` (`T100`); tiếp tục từ nhánh `main` nếu cần đồng bộ bảng Xu/Nhiệm vụ lên backend PostgreSQL (`/v1/cafe/quests`).
