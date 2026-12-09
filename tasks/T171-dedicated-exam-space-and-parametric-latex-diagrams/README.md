# T171 — Vào thẳng không gian Phòng thi riêng khi bấm Tạo đề & Hình tự sinh chuẩn LaTeX khớp thông số đề (Web + Android)

- **Trạng thái:** `done`
- **Owner:** AI Agent
- **Created:** 2026-12-09
- **Roadmap Slice:** R1 / Dedicated Fullscreen Exam Space & Parametric LaTeX Geometry/Graph Engine

## Mục tiêu
1. **Bấm Tạo đề là vào thẳng 1 không gian Phòng làm bài riêng biệt (Web/iPhone PWA & Android App):**
   - **Web (`AiPracticeAndTutorScreen.tsx`):** Đưa toàn bộ không gian Phòng làm đề ra `document.body` qua `createPortal` (`100vw × 100dvh`) ngay khi người dùng bấm `Tạo đề ngay` / `Bắt đầu làm đề` (không còn bị kẹt trong khung `.modal-sheet` hay dính mảng chọn môn phía trên).
   - **Android (`diagnostic_practice_sheet.dart` & `app_settings_screen.dart`):** Tách màn Cấu hình tạo đề (chọn môn, số câu `6 / 12 / 22 / 28`, chế độ) → bấm `Tạo đề ngay` mở trang `Scaffold` Phòng làm đề riêng toàn màn hình, ẩn hoàn toàn thanh chọn môn/cấu hình, đồng bộ thanh Áp lực thời gian + Đốt giờ thật + `Bảng câu`.
2. **Hình tự sinh chuẩn LaTeX theo đúng phương trình & giả thiết đề bài (Web + Android + Backend):**
   - Mọi nhãn, ký hiệu, công thức, tọa độ trên hình vẽ đều hiển thị bằng **KaTeX / `Math.tex`** chuẩn LaTeX.
   - Hình học và đồ thị tự dựng theo đúng dữ liệu bài:
     - `cylinder_cone`: đúng cấu trúc trụ/nón/ghép, nhãn `$r$`, `$h$`, chiều cao nón và ràng buộc `$S = \dots\pi\text{ m}^2$`.
     - `space_pyramid`: đúng đáy tam giác `$S.ABC$` hoặc tứ giác `$S.ABCD$`, dựng `$S$` thẳng đứng trên `$A$` khi `$SA \perp$` đáy (có ký hiệu góc vuông tại `$A$`) hoặc trên tâm `$O$` khi chóp đều.
     - `space_oxyz`: chiếu đúng tọa độ điểm `$M(x_0;\,y_0;\,z_0)$` thực tế và vẽ mặt cầu tâm `$I$`, bán kính `$R$` khi đề nêu mặt cầu.
     - `function_graph`: vẽ đúng 2 nhánh hypebol và đường tiệm cận đứt nét `$x = -d/c$`, `$y = a/c$` cho hàm phân thức $y = \frac{ax+b}{cx+d}$, hoặc vẽ đúng đường cong đa thức bậc hai/bậc ba theo hệ số thật của đề.
     - `variation_table`, `harmonic_wave`, `bar_chart`: toàn bộ mốc cực trị, biên độ, tần số lấy trực tiếp từ số liệu đề bài.
