# Bàn giao nhiệm vụ — T157

- **Trạng thái cuối:** `done`
- **Đã hoàn thành:**
  1. **Tích hợp engine KaTeX chuẩn offline (`flutter_math_fork: ^0.7.4`) cho App Android Flutter (`app/pubspec.yaml`, `app/lib/ui/core/widgets/math_formula_text.dart`):**
     - Phân đoạn thông minh cả LaTeX tường minh (`$...$`, `$$...$$`, `\(...\)`, `\[...\]`), lệnh TeX trần không dấu `$` (`\frac`, `\sqrt`, `\sqrt[n]`, `\int`, `\sum`, `\lim`, `\vec`, `\overrightarrow`, `\begin{cases}...\end{cases}`) lẫn biểu thức Toán – Lý – Hóa trong văn xuôi (`CH3COOC2H5`, `H2SO4`, `véc-tơ chỉ phương u`, `2√2`, `(2x-1)/(x+1)`, `log_2(x)`), render bằng `Math.tex` offline kèm `onErrorFallback` an toàn.
     - Bổ sung `_KatexIntrinsicSafeBox` (`RenderProxyBox` xử lý `computeDryLayout` và kích thước intrinsic để `Math.tex` hoạt động mượt bên trong `AlertDialog` & `ChoiceChip`), `FittedBox(fit: BoxFit.scaleDown)` chống tràn ngang ở `320dp @ 200%`, và `ExcludeSemantics` giúp TalkBack đọc nhãn chuẩn một lần không đánh vần lẻ từng ký tự.
  2. **Chuẩn hóa LaTeX phủ kín từng mục trên toàn bộ App Flutter:**
     - `mindclock_cards.dart` (`MindClockButton` + `MindClockNoticeBanner`), `math_input_keypad.dart` (thêm phím `$\frac{a}{b}$` & preview KaTeX), `question_diagram_card.dart` (tiêu đề hình minh họa).
     - `morning_question_popup_dialog.dart` (đề bài, đáp án A/B/C/D, ý con & phương án mini-quiz, phản hồi chấm, chẩn đoán chỗ dễ nhầm, cách sửa, gợi ý 1 bước, lời giải).
     - `diagnostic_practice_sheet.dart` (tiêu đề chuyên đề, đoạn tư liệu/đề dẫn, đề bài, phương án Phần I, mệnh đề Đúng/Sai Phần II, gợi ý đơn vị Phần III, chip công thức chống khoanh bừa, thẻ chấm & lời giải ngay sau mỗi câu, bảng chữa tổng kết cuối bài).
     - `today_screen.dart`, `onboarding_setup_screen.dart`, `me_guest_screen.dart` (kế hoạch học, chuyên đề báo thức sáng, danh sách chuyên đề đã học, toàn bộ thẻ **Sổ tay Lỗi sai cần sửa**).
     - `commitment_group_screen.dart`, `cafe_hub_screen.dart` (chọn câu đăng cứu bồ, đề trên Bảng Cứu Bồ, phương án hộp thoại cứu bồ, lời giải đồng đội đã cứu bồ, và Chốt ca 3 câu 90s trong Quán Cafe).
- **Kiểm thử & Môi trường (`2026-12-08`, Windows 11 + Flutter SDK + Android Gradle Release):**
  - `flutter analyze --no-pub`: **`No issues found!`**.
  - `flutter test --no-pub`: **`189/189 passed`** (gồm `t157_flutter_full_latex_test.dart` `4/4`, `t155_focus_lock_pot_and_bounty_test.dart` `3/3`, `t065_math_notation_test.dart` `3/3`, `math_formula_and_keypad_test.dart` `1/1` và toàn bộ 178 test hồi quy).
  - Product APK mới: `dist/apk/mindclock-release.apk` (**`91,144,866` bytes / `86.92 MB`**, SHA256 `DF386E95FC30F82DE3CDB5C9A394847053300B7AE4E2D3464576698D58052387`).
- **Rủi ro còn lại:** Không. Font KaTeX đã đóng gói 100% offline trong APK nên hiển thị chuẩn kể cả khi điện thoại mất mạng lúc chuông báo thức sáng reo.
- **Nhánh & Commit trên `origin/main`:** `main` — commit `e232c29` (`e232c29106de749296b5f554b68f6a80f6352037`).
- **Điểm tiếp tục chính xác:** Cài đặt `dist/apk/mindclock-release.apk` trên thiết bị Android thật để trải nghiệm đồng bộ với Web https://mindclock.ieltsoasis.site.
