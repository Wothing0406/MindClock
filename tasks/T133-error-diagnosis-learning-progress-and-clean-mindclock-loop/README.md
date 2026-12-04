# T133 — Trọng Tâm Học Tập Theo Góp Ý Cô Giáo: Đề Sáng Hybrid Tăng Dần Độ Khó, Ngân Hàng Chẩn Đoán Sửa Lỗi Sai, Hồ Sơ "Đã Học Được Gì" & Tinh Gọn MindClock Game Cafe

- **Trạng thái:** `done`
- **Mục tiêu:** Giải quyết trọn vẹn góp ý sư phạm của Cô giáo, ý tưởng bộ đề Hybrid của người dùng và trải nghiệm thực tế trên điện thoại:
  1. **Bộ Đề Sáng Hybrid Archetype + Python Exact Solver Tăng Dần Độ Khó Theo Ngày (`morning_deck_service.py`):**
     - Lấy cảm hứng cấu trúc phân tầng từ `VNHSGE` / `VMLU` nhưng tuân thủ tuyệt đối bản quyền `AGENTS.md §3` (0% sao chép nguyên văn đề bên thứ ba chưa duyệt bản quyền).
     - Chuẩn bị trước Bộ Đề Sáng (`POST /v1/learning/morning-deck/prepare` & `GET /v1/learning/morning-deck`: `1 alarm_primary + 3 practice`), tính đáp án chính xác 100% bằng Python Solver + 3 bẫy lỗi sai thực tế + khóa số liệu khi AI diễn đạt + chống trùng lặp bằng `SHA256 content_hash` và tự nâng dần **Bậc 1 Nhận biết → Bậc 4 Vận dụng cao** theo chuỗi sáng & mastery.
  2. **Ngân Hàng Chẩn Đoán Lỗi Sai & Sổ Tay Khắc Phục Lỗi (`DiagnosticQuestionBank` + `LearningProgressLedger`):**
     - Chọn nhầm phương án nào chỉ đích danh nguyên nhân sai của phương án đó (`optionMisconceptionsVi`) kèm hướng dẫn sửa từng bước (`stepByStepFixVi`), lưu vào **Sổ tay Lỗi sai** và thưởng `+5 Xu` khi tự giải đúng lại.
  3. **Thể Hiện Rõ Người Dùng Đã Luyện Tập Bao Nhiêu & Đã Học Được Những Gì:**
     - **Tab 1 (`today_screen.dart`):** Khối `Rèn luyện & Sửa lỗi hôm nay` kèm nhãn `Bậc X/4` & nút `Sửa N lỗi sai ngay (+5 Xu)`.
     - **Tab 3 (`me_guest_screen.dart`):** Bảng `Hành trình Rèn luyện & Chuyên đề Đã học` hiển thị Tổng câu đã luyện · Độ chính xác (%) · Phút tập trung MindClock · Lỗi sai đã khắc phục · Danh sách chuyên đề theo môn & Sổ tay lỗi sai.
  4. **Tinh Gọn Game Cafe Godot 4.3 Đúng Bản Chất `MindClock`:**
     - Nâng cỡ chữ `17px–26px`, gỡ bỏ 5 nút đồng hồ trùng lặp, bổ sung `Quầy Nước` 1 chạm trên thanh đầu màn (bày ly nước lên bàn học, bỏ chỉ số `+HP/+Công`).
     - Chuẩn hóa 3 không gian `Sảnh Quán` · `Phòng Tập Trung` (Đồng hồ Pixel & ly nước đặt rõ trên mặt bàn gỗ + đếm ngược `34px` + vòng lặp 3 bước) · `Thách Đấu Nhóm` (thi đua giải bộ đề chuyên đề có giải thích lỗi sai).
- **Nguồn yêu cầu:** Góp ý sư phạm từ Cô giáo & ý tưởng kỹ thuật của người dùng ngày `04/12/2026`.
- **Phạm vi file đã cập nhật:**
  - Task & Docs: `tasks/T133-error-diagnosis-learning-progress-and-clean-mindclock-loop/*`, `docs/00-start/01-hien-trang.md`
  - Backend FastAPI: `services/api/app/services/morning_deck_service.py`, `services/api/app/{schemas.py,routes/v1.py}`, `services/api/tests/test_t133_error_diagnosis_and_learning_summary.py`
  - Flutter App: `app/lib/domain/models/{learning_progress_models.dart,guest_workspace.dart}`, `app/lib/domain/services/diagnostic_question_bank.dart`, `app/lib/ui/features/guest_shell/view_models/guest_workspace_view_model.dart`, `app/lib/ui/features/guest_shell/views/{today_screen.dart,me_guest_screen.dart,diagnostic_practice_sheet.dart,morning_question_popup_dialog.dart}`, `app/lib/ui/features/cafe/views/godot_cafe_fullscreen_host.dart`, `app/test/t133_error_diagnosis_and_mastery_ledger_test.dart`
  - Godot 4.3 Engine: `game_godot/scripts/{cafe_state.gd,cafe_main_controller.gd,npc_actor.gd}`, `game_godot/tests/test_cafe_headless.gd`, `app/assets/godot_cafe/*`
- **Điểm tiếp tục:** Xem `handoff.md`.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và rà soát trực tiếp các ảnh UI hiện tại.
- [x] Đã xác định mâu thuẫn/điểm dư thừa và ghi rõ hướng tinh gọn.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ (`AC-01..AC-05`).
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường.
- [x] Docs chuẩn (`01-hien-trang.md`) được cập nhật đồng bộ.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.
