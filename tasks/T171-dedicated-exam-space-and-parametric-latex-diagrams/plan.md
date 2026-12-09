# Plan — T171

1. **[DONE] Lát 1 — Backend (`services/api/app/services/question_generator.py`):**
   - Nâng cấp `infer_question_diagram_spec` trích xuất hệ số hàm phân thức $y = \frac{ax+b}{cx+d}$ (cả cú pháp LaTeX `\frac{...}{...}` và `(ax+b)/(cx+d)`), đa thức bậc 2/3, quan hệ vuông góc hình chóp (`SA ⊥` vs `SO ⊥`), bán kính mặt cầu `Oxyz`, biên độ/pha dao động và nhãn chuẩn TeX (`*Tex`).
2. **[DONE] Lát 2 — Web / iPhone PWA (`apps/ios-pwa/`):**
   - `AiPracticeAndTutorScreen.tsx`: chuyển sang `createPortal(..., document.body)` + trạng thái `inExamRoom` kích hoạt ngay khi bấm `Tạo đề ngay` / `Bắt đầu làm đề`.
   - `QuestionDiagramCard.tsx`: bộ dựng SVG tham số động kết hợp lớp nhãn KaTeX `<MathText />` định vị chính xác cho cả 7 loại hình (`cylinder_cone`, `space_pyramid`, `space_oxyz`, `function_graph`, `variation_table`, `harmonic_wave`, `bar_chart`).
3. **[DONE] Lát 3 — Android Flutter (`app/`):**
   - `diagnostic_question_bank.dart` & `question_diagram_card.dart`: lưu & truyền `diagramParams` đầy đủ, dựng hình tham số động kèm nhãn `Math.tex` chuẩn LaTeX cho cả 7 loại hình.
   - `diagnostic_practice_sheet.dart` & `app_settings_screen.dart`: thêm màn `_AndroidExamSetupSheet` (`Cấu hình bộ đề`) và mở `MaterialPageRoute(fullscreenDialog: true)` Phòng làm đề riêng toàn màn hình khi bấm `Tạo đề ngay`.
4. **[DONE] Lát 4 — Kiểm thử, đóng gói APK (`mindclock-android.apk`), deploy VPS (`https://mindclock.online`) & push GitHub.**
