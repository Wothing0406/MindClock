# T157 — Chuẩn Hóa Render LaTeX (KaTeX `flutter_math_fork`) Toàn Diện Từng Mục Trên App Android Flutter

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. Tích hợp engine KaTeX chuẩn offline (`flutter_math_fork: ^0.7.4`) vào `app/pubspec.yaml` và nâng cấp `MathFormulaText` để tự động phân đoạn & render chuẩn LaTeX cho cả chuỗi TeX tường minh (`$...$`, `$$...$$`, `\(...\)`, `\[...\]`, `\frac`, `\sqrt`, `\sqrt[n]`, `\int`, `\sum`, `\lim`, `\vec`, `\overrightarrow`, `\begin{cases}`) lẫn công thức Toán – Lý – Hóa viết lẫn trong câu tiếng Việt (`CH3COOC2H5`, `H2SO4`, `Fe^{3+}`, `véc-tơ chỉ phương u`, `2√2`, `√(1²+2²)`, `(2x-1)/(x+1)`, `log_2(x-3)`), kèm `_KatexIntrinsicSafeBox` cho `AlertDialog`/`ChoiceChip`, `ExcludeSemantics` cho TalkBack, chống tràn ngang trên màn hẹp `320dp @ 200%` và fallback an toàn không bao giờ vỡ UI.
  2. Thay thế toàn bộ `Text(...)` thô bằng `MathFormulaText` ở **tất cả từng mục** có hiển thị đề bài, đoạn tư liệu, phương án chọn, gợi ý, chẩn đoán lỗi, lời giải và sổ tay lỗi sai trên App Flutter:
     - **Báo thức sáng & Popup Giải Câu Sáng** (`morning_question_popup_dialog.dart`, `mindclock_cards.dart`): đề bài, đáp án A/B/C/D, ý con & đáp án mini-quiz, phản hồi chấm, chẩn đoán chỗ dễ nhầm, cách sửa, gợi ý 1 bước, lời giải khi đóng lượt.
     - **Luyện đề 3 phần & Chữa bài chi tiết** (`diagnostic_practice_sheet.dart`): tiêu đề chuyên đề, đoạn tư liệu/đề dẫn (`contextPassageVi`), đề bài, phương án Phần I, mệnh đề Đúng/Sai Phần II, gợi ý đơn vị Phần III, chip công thức chống khoanh bừa, **thẻ chấm & lời giải ngay sau mỗi câu** (`_buildDiagnosticFeedbackCard`) và **bảng chữa tổng kết cuối bài** (`_buildQuestionSolutionReviewCard`).
     - **Trang Hôm nay, Kế hoạch khởi tạo & Trang Cá nhân / Sổ tay lỗi sai** (`today_screen.dart`, `onboarding_setup_screen.dart`, `me_guest_screen.dart`): kế hoạch học hôm nay, chuyên đề báo thức sáng, danh sách chuyên đề đã học, và toàn bộ thẻ **Sổ tay Lỗi sai cần sửa**.
     - **Nhóm học chung & Bảng Cứu Bồ + Quán Cafe Chốt Ca 90s + Bàn phím Toán + Thẻ Hình minh họa** (`commitment_group_screen.dart`, `cafe_hub_screen.dart`, `math_input_keypad.dart`, `question_diagram_card.dart`).
- **Nguồn yêu cầu:** Yêu cầu trực tiếp của người dùng ngày `2026-12-08`.
- **Liên quan:** `T060`, `T065`, `T155`, `T156`.

## Cổng trước coding

- [x] Đã đọc `AGENTS.md`, `app/pubspec.yaml`, `math_formula_text.dart` và rà soát toàn bộ `49` file UI trong `app/lib/ui/` + `/blast-radius` trên `app/test/`.
- [x] Đã chốt `[Phân tích & Mở rộng]` (Luồng dữ liệu thật, 4 trạng thái UI, Điểm mù/Rủi ro).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả thực tế, ngày/môi trường.
- [x] Docs chuẩn (`docs/00-start/01-hien-trang.md`) cập nhật & `check_task_records.py` PASS.
- [x] `handoff.md` ghi SHA đã push lên `origin/main`.
