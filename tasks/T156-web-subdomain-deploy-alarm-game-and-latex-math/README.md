# T156 — Deploy Web Lên Subdomain Riêng (`mindclock.ieltsoasis.site`), Luồng Báo Thức → Mở Thẳng Câu Hỏi + Game Quán Cafe Trên Web & Chuẩn Hóa LaTeX Toán – Lý – Hóa Đa Nền Tảng

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Deploy Web lên tên miền có sẵn nhưng tách hướng riêng:** Trỏ `https://mindclock.ieltsoasis.site` (và `https://web.ieltsoasis.site`) qua Cloudflare Tunnel `mindclock-exam` vào cụm `ios-pwa` + `ios-web-api` tách riêng, giữ nguyên `https://api.ieltsoasis.site` cho Android API, dùng chung PostgreSQL & Redis.
  2. **Hoàn thiện luồng Báo thức → Mở Câu Hỏi rõ ràng & Game Quán Cafe đầy đủ trên Web:**
     - Canh giờ chuông kêu trực tiếp trên Web (`WebAlarmRingerModal.tsx`, âm lượng tăng dần, tự tắt sau 15 phút, chế độ Thử thách ẩn Hoãn → bấm **"Mở câu hỏi tắt chuông"** tạm im `02:00` mở thẳng câu hỏi đúng môn của báo thức đó) + mở thẳng từ Phím tắt iPhone / Thông báo qua `/?action=start-challenge&alarmId=...` + nút **"Kêu thử & Mở câu"** 1 chạm.
     - Tích hợp tab **Quán Cafe** (`/godot-cafe/` Godot 4.3 WebGL2 + cầu nối `window.MindClockHost`) đồng bộ ví Xu, phút học thật và câu hỏi với tài khoản Web/Android.
  3. **Chuẩn hóa định dạng LaTeX & Công thức Toán – Lý – Hóa trên Web, Android Flutter & Godot Cafe:**
     - Web PWA: KaTeX local (`<MathText />`) tự render cả LaTeX (`$...$`, `\frac`, `\sqrt`, `\vec`, `\int`, `\Delta`...) lẫn biểu thức Toán/Lý/Hóa (`CH3COOC2H5`, `H2SO4`, `Fe^{3+}`, `véc-tơ ... u =`, `x^3 - 3x`, `10^-6`, `2√2`).
     - Android Flutter: Nâng cấp `MathFormulaText` (phân số 2 tầng, căn thức có gạch đỉnh, mũi tên vectơ, chỉ số Hóa – Lý) cho toàn bộ đề bài, đáp án A/B/C/D, mệnh đề Đúng/Sai và lời giải + sửa tràn landscape `CafeLandscapeGameScreen`.
     - Godot Cafe: Khung `quiz_modal` giấy kem – gỗ ấm đồng bộ + `format_math_chem_vi` hiển thị sạch công thức Toán – Lý – Hóa.
- **Nguồn yêu cầu:** Yêu cầu trực tiếp của người dùng ngày `2026-12-08`.
- **Liên quan:** `T153`, `T154`, `T155`.

## Cổng trước coding

- [x] Đã đọc `AGENTS.md`, `01-hien-trang.md`, hạ tầng Cloudflare Tunnel `mindclock-exam` và kiểm tra toàn bộ nơi hiển thị công thức trên Web, Android, Godot.
- [x] Đã chốt `[Phân tích & Mở rộng]` (Luồng dữ liệu thật, 4 trạng thái UI, Điểm mù/Rủi ro).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả thực tế, ngày/môi trường.
- [x] Docs chuẩn (`docs/00-start/01-hien-trang.md`) cập nhật & `check_task_records.py` PASS.
- [x] `handoff.md` ghi SHA đã push lên `origin/main`.
