# T158 — Thu Gọn Trang Cá Nhân, Làm Sạch Giao Diện Luyện Đề Dễ Nhìn + Đồng Hồ Đốt Giờ Học Thật & Chuẩn Hóa LaTeX Cho Cả Hình Minh Họa, Số, Tọa Độ, Ký Hiệu

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Thu gọn Trang cá nhân (`MeGuestScreen`) — cắt bỏ các khối dư thừa:**
     - Thay 4 hộp thống kê khổng lồ xếp chồng dọc hết màn hình (`3 câu`, `33%`, `0 phút`, `0 lỗi`) bằng **1 thanh chỉ số ngang 4 cột siêu gọn** (`Đã làm` · `Đúng` · `Giờ học` · `Đã sửa` — bỏ chữ thừa `"Phút tập trung MindClock"`), thu gọn danh sách chuyên đề thành dòng mỏng gọn và bỏ các dòng chữ lặp lại thông tin đã có ở chip môn học/hồ sơ.
  2. **Chuẩn hóa LaTeX cho cả Hình minh họa (`QuestionDiagramCard`), Số, Tọa độ, Phương trình & Ký hiệu (`MathFormulaText`, `mathChemFormatter.ts`, `cafe_state.gd`):**
     - Nâng cấp `QuestionDiagramCard` (Flutter) & `QuestionDiagramCard.tsx` (Web SVG + KaTeX) & `_quiz_diagram_canvas` (Godot Cafe): vẽ nhãn trục/đỉnh/cực trị/biên độ trên hình bằng **KaTeX thật (`Math.tex`)** (*O*, *x*, *y*, *z*, $y'$, $-\infty$, $+\infty$, $x_1$, $x_2$, $+A$, $-A$, $y = f(x)$, hình chóp không gian $S.ABC$ khi đề có khối chóp/tứ diện) và trích xuất trực tiếp tọa độ/vectơ thật từ đề bài (`$M(1;\,2;\,3)$`, `$\vec{u} = (1;\,-2;\,2)$`) hiển thị ngay trên chú thích hình.
     - Nâng cấp `MathFormulaText` & `mathChemFormatter.ts`: nhận diện chuẩn cả tọa độ điểm & mặt phẳng (`M(1; 2; 3)`, `A(2; 1; 5)`, `(Oxy)`), phương trình vectơ (`véc-tơ chỉ phương u = (1; -2; 2)`), ký hiệu hình học & vật lí (`△ABC`, `SA ⊥ (ABCD)`, `d ∥ (P)`, `∠ABC`, `60°`, `|v|`, `3·10^8`, chữ Hy Lạp `Δ, π, Ω, α...`), và phân số độc lập (`-3/5`, `= -3/5`).
  3. **Thiết kế lại Luyện Đề dễ nhìn, bỏ rườm rà & gắn Đồng Hồ Đốt Giờ Học Thật (`DiagnosticPracticeSheet` & Godot `quiz_modal`):**
     - Cắt bỏ các banner chữ dài phía trên đề, xóa dòng chuyên đề lặp 2 lần, tách huy hiệu tròn `A` / `B` / `C` / `D` khỏi công thức KaTeX, tự tách dòng trước `a) b) c) d)` và từng bước lời giải.
     - **Đồng hồ Đếm Giờ & Đốt Giờ Học Thật (`_liveStudyTicker` / `_lbl_quiz_burn_timer`)**: Đếm giây thực tế ngay khi mở đề, chặn treo máy AFK (trần `180s`/câu và chỉ tính khi có làm bài thật `answered > 0`), tự động cộng phút học thật vào `workspaceViewModel.addMindClockFocusMinutes(...)` để Trang cá nhân cập nhật đúng số phút học thật thay vì `0 phút`.
     - Làm sạch toàn bộ `71/71` bản ghi `generated_questions` cũ trong PostgreSQL (`remaining_dirty = 0`) và nâng `sw.js` lên `mindclock-ios-shell-v3` (network-first `/godot-cafe/`) để chặn hoàn toàn việc trình duyệt phục vụ cache `index.pck` cũ.
- **Nguồn yêu cầu:** Yêu cầu trực tiếp + 3 ảnh chụp màn hình của người dùng ngày `2026-12-08`.
- **Liên quan:** `T133`, `T149`, `T151`, `T156`, `T157`.

## Cổng trước coding

- [x] Đã phân tích 3 ảnh chụp màn hình của người dùng, đọc `me_guest_screen.dart`, `diagnostic_practice_sheet.dart`, `question_diagram_card.dart`, `math_formula_text.dart`, `cafe_main_controller.gd`, `sw.js` và quét `/blast-radius` toàn bộ `app/test/`.
- [x] Đã chốt `[Phân tích & Mở rộng]` (Luồng dữ liệu thật, 4 trạng thái UI, Điểm mù/Rủi ro).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả thực tế, ngày/môi trường.
- [x] Docs chuẩn (`docs/00-start/01-hien-trang.md`) cập nhật & `check_task_records.py` PASS.
- [x] `handoff.md` ghi SHA đã push lên `origin/main`.
