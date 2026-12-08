# Kế hoạch thực hiện — T157

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Khởi tạo hồ sơ `tasks/T157-flutter-app-full-latex-rendering/`, chốt `[Phân tích & Mở rộng]` và rà toàn bộ các mục hiển thị công thức trong `app/lib/ui/` | Đủ danh sách từng mục và AC ↔ TC | [x] |
| 2 | Thêm `flutter_math_fork: ^0.7.4` vào `app/pubspec.yaml` và nâng cấp `app/lib/ui/core/widgets/math_formula_text.dart` (bộ tách đoạn LaTeX + Toán/Lý/Hóa sang KaTeX `Math.tex`, `_KatexIntrinsicSafeBox` hỗ trợ dry-layout cho `AlertDialog`/`ChoiceChip`, `ExcludeSemantics` cho TalkBack, chống tràn `320dp @ 200%`) + mở rộng `mindclock_cards.dart`, `math_input_keypad.dart`, `question_diagram_card.dart` | KaTeX render mượt offline, tương thích `t060` & `t065` | [x] |
| 3 | Gắn `MathFormulaText` phủ kín từng mục trên `morning_question_popup_dialog.dart`, `diagnostic_practice_sheet.dart`, `today_screen.dart`, `me_guest_screen.dart`, `commitment_group_screen.dart`, `cafe_hub_screen.dart`, `onboarding_setup_screen.dart` | Không còn mục đáp án/đề dẫn/gợi ý/lời giải/sổ tay lỗi sai nào dùng `Text` thô cho công thức | [x] |
| 4 | Viết `app/test/t157_flutter_full_latex_test.dart` kiểm thử từng mục (Popup Báo thức sáng, Luyện đề 3 phần + thẻ chấm + bảng chữa, Sổ tay lỗi sai, Bảng Cứu Bồ, Chốt ca Cafe, `320dp @ 200%`), chạy `flutter analyze`, full `flutter test` và build Product APK `dist/apk/mindclock-release.apk` | `0` lỗi analyze, `189/189` test PASS, APK release mới có SHA256 | [x] |
| 5 | Cập nhật `docs/00-start/01-hien-trang.md` + `handoff.md`, chạy `check_task_records.py`, commit chọn lọc và push lên `origin/main` | Có commit SHA xác thực trên `origin/main` | [x] |
