# Đặc tả nhiệm vụ — T156

## 1. Acceptance Criteria (AC)
- **AC-01 (Tên miền Web tách hướng & chạy live):** `https://mindclock.ieltsoasis.site` phục vụ ứng dụng Web MindClock (`ios-pwa` + `ios-web-api` + `/godot-cafe/`), trong khi `https://api.ieltsoasis.site` vẫn phục vụ nguyên vẹn Backend Android `/v1/*`; dùng chung cơ sở dữ liệu PostgreSQL.
- **AC-02 (Báo thức → Mở thẳng Câu hỏi & Game Quán Cafe trên Web):**
  - Khi báo thức điểm giờ trên Web hoặc bấm **"Kêu thử & Mở câu hỏi"**, hiện màn Chuông Báo Thức Đang Kêu có chuông Web Audio tăng dần (tự dừng sau tối đa 15 phút); báo thức Thử thách ẩn nút Hoãn và bấm **"Mở câu hỏi tắt chuông"** đưa thẳng sang câu hỏi đúng môn của báo thức đó.
  - Khi mở từ Phím tắt iPhone hoặc Thông báo (`/?action=start-challenge&alarmId=...`), vào thẳng màn câu hỏi của đúng báo thức đó.
  - Tab **Quán Cafe** trên Web mở và chơi trực tiếp Game Cafe Godot 4.3 WebGL2 đồng bộ Xu & phút học thật.
- **AC-03 (Chuẩn hóa LaTeX & Công thức Toán – Lý – Hóa trên Web, Android & Godot):**
  - Không còn mã LaTeX thô (`\frac`, `\sqrt`, `\vec`, `$...$`) hay công thức Hóa/Toán/Lý dính chữ thô (`CH3COOC2H5`, `x^2`, `10^-6`, `véc-tơ chỉ phương u =`) trên đề bài, các lựa chọn A/B/C/D, mệnh đề Đúng/Sai và lời giải ở cả Web (KaTeX), Android Flutter (`MathFormulaText`) và Godot Cafe (`format_math_chem_vi`).
- **AC-04 (Giao diện sạch & Kiểm thử thực tế):** `0` nhãn kỹ thuật bị cấm trên UI; toàn bộ `vitest`, `vite build`, `pytest`, `flutter analyze`, `flutter test` (`184+` tests), `build_godot_cafe.py`, `assembleRelease` APK và `curl` kiểm chứng tên miền thật đều PASS.
