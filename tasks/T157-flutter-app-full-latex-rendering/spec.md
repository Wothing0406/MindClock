# Đặc tả kỹ thuật — T157

## `[Phân tích & Mở rộng]` (Theo AGENTS.md §3)

1. **Luồng dữ liệu thật:**
   - Chuỗi đề bài, đoạn tư liệu, phương án A/B/C/D, mệnh đề Đúng/Sai, gợi ý, lời giải và ghi chú cứu bồ từ Backend API (`/v1/exams/generate*`, `/v1/alarms/...`, `/v1/commitment-groups/...`) hoặc kho đề offline (`DiagnosticQuestionBank`, `SoloTrainingQuestionBank`) → đi qua bộ phân đoạn `MathFormulaText.tokenizeSegments` → tách chính xác phần văn xuôi tiếng Việt và phần công thức (LaTeX `$...$`, `$$...$$`, `\(...\)`, `\[...\]`, lệnh TeX trần `\frac`, `\sqrt`, `\int`, `\lim`, `\vec`, `\begin{cases}`, công thức Hóa học IUPAC `CH3COOC2H5`/`H2SO4`, vectơ văn xuôi `véc-tơ chỉ phương u`, căn `2√2`, phân số `(2x-1)/(x+1)`) → chuyển về TeX chuẩn `toCanonicalLatex` → render bằng engine KaTeX offline `flutter_math_fork` (`Math.tex`) kèm nhãn `Semantics` đọc tự nhiên cho TalkBack.
2. **4 trạng thái UI:**
   - *(a) Đang tải:* Giữ nguyên skeleton / thanh tiến trình nhẹ của từng màn, không giật layout vì font KaTeX được đóng gói sẵn offline trong APK.
   - *(b) Chưa có dữ liệu / chuỗi rỗng:* `MathFormulaText('')` trả `Text('')` gọn nhẹ, không sinh `WidgetSpan` rỗng.
   - *(c) Lỗi cú pháp LaTeX / mất mạng:* Hoạt động 100% offline (không gọi CDN); nếu chuỗi LaTeX từ AI bị cụt ngoặc nhọn (VD: `\frac{1}{`), `Math.tex(onErrorFallback: ...)` tự động chuyển về bản công thức chuẩn hóa dễ đọc, tuyệt đối không văng exception hay hiện chữ báo lỗi đỏ trên màn học sinh.
   - *(d) Công thức quá dài / màn hình hẹp `320dp @ 200%` / bấm liên tục:* Từng cụm công thức KaTeX dài được bọc `FittedBox(fit: BoxFit.scaleDown)` / cuộn ngang an toàn theo bề rộng khung cha (`LayoutBuilder`), không bao giờ gây `RenderFlex overflowed`; văn bản thuần không chứa công thức đi thẳng qua `Text(...)` không tốn chi phí dựng cây KaTeX.
3. **Điểm mù / Rủi ro & Cách xử lý:**
   - *Rủi ro 1 — Nhầm từ tiếng Việt/tiếng Anh viết hoa thành công thức Hóa học (VD: `PHẦN I`, `CHỌN`, `Oxyz`, `UAV`):* Chỉ nhận diện token Hóa học khi toàn bộ token khớp bảng nguyên tố IUPAC có chứa chữ số chỉ số hoặc điện tích (`isValidChemicalFormula`) và loại trừ từ viết hoa tiếng Việt/tên trục `Oxy`, `Oxyz`.
   - *Rủi ro 2 — Nút bấm `MindClockButton` và banner `MindClockNoticeBanner` trước đây ép kiểu `String label` vẽ bằng `Text` thuần làm lộ mã LaTeX ở đáp án báo thức sáng và gợi ý:* Mở rộng `MindClockButton` nhận `Widget? labelWidget` (vẫn giữ `label` cho `Semantics`) và cho `MindClockNoticeBanner` tự dùng `MathFormulaText` khi chuỗi chứa công thức.
   - *Rủi ro 3 — Tương thích ngược với toàn bộ `185` bài test hiện có (`t060`, `t065`, `find.text`):* Văn bản không chứa công thức giữ nguyên `Text` thuần; giữ nguyên hàm `normalizeReadableSymbols` cho TalkBack `Semantics` và đảm bảo các chỉ số đơn giản/KaTeX không nuốt ký tự đơn vị đứng cạnh (`10^-6m`, `H_2O`).

## Acceptance Criteria (AC)

- **AC-01:** `app/pubspec.yaml` tích hợp `flutter_math_fork` offline; `MathFormulaText` render chuẩn KaTeX (`Math.tex`) cho cả LaTeX tường minh (`$...$`, `$$...$$`, `\(...\)`, `\[...\]`, `\frac`, `\sqrt`, `\sqrt[n]`, `\int`, `\sum`, `\lim`, `\vec`, `\overrightarrow`, `\begin{cases}`) và công thức Toán – Lý – Hóa trong văn bản (`CH3COOC2H5`, `H2SO4`, `véc-tơ ... u`, `2√2`, `(2x-1)/(x+1)`, `log_2(x)`), có `onErrorFallback` an toàn và không tràn ở `320dp @ 200%`.
- **AC-02:** Tất cả từng mục hiển thị nội dung học tập trên App (`morning_question_popup_dialog.dart`, `diagnostic_practice_sheet.dart`, `today_screen.dart`, `me_guest_screen.dart`, `commitment_group_screen.dart`, `cafe_hub_screen.dart`, `math_input_keypad.dart`, `question_diagram_card.dart`, `mindclock_cards.dart`) đều render qua `MathFormulaText`, không còn sót mục nào hiển thị mã LaTeX thô.
- **AC-03:** `flutter analyze --no-pub` `0` lỗi, toàn bộ test cũ + test mới `t157_flutter_full_latex_test.dart` PASS 100%, đóng gói lại Product APK `dist/apk/mindclock-release.apk` thành công.
