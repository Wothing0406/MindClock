# Bàn giao nhiệm vụ — T156

- **Trạng thái cuối:** `done`
- **Đã hoàn thành:**
  1. **Deploy Web lên tên miền có sẵn nhưng trỏ hướng riêng:** Cấu hình Cloudflare Tunnel `mindclock-exam` (`deploy/selfhost/cloudflared-mindclock.yml`) và cụm Docker `ios-pwa` + `ios-web-api` để **`https://mindclock.ieltsoasis.site`** và **`https://web.ieltsoasis.site`** chạy độc lập tách khỏi **`https://api.ieltsoasis.site`** (Android API), dùng chung PostgreSQL 16 (`0016_focus_pot_bounties`), Redis 7 và `LOCAL_AUTH_JWT_SECRET`.
  2. **Luồng Báo thức → Mở thẳng Câu hỏi rõ ràng + Đầy đủ Game Quán Cafe trên Web:**
     - `WebAlarmRingerModal.tsx`: Canh giờ báo thức từng giây + nút **"Kêu thử & Mở câu"** 1 chạm, phát chuông Web Audio âm lượng tăng dần (tự dừng sau tối đa 15 phút), chế độ Thử thách ẩn Hoãn và bấm **"Mở câu hỏi tắt chuông"** (tạm im chuông `02:00`, quá hạn nhắc lại) đưa thẳng vào câu hỏi đúng môn của báo thức; hỗ trợ mở trực tiếp qua `/?action=start-challenge&alarmId=<id>`.
     - `CafeGameScreen.tsx` + `nginx.conf` (`/godot-cafe/`): Tab thứ 4 **`Quán Cafe`** chạy đầy đủ Godot 4.3 WebGL2 ngay trên Web kèm cầu nối `window.MindClockHost` đồng bộ ví Xu, phút học thật và hoạt động học tập.
  3. **Chuẩn hóa LaTeX & Công thức Toán – Lý – Hóa đa nền tảng:**
     - Web (`mathChemFormatter.ts` + `MathText.tsx`): KaTeX offline render cả LaTeX (`$...$`, `\frac`, `\sqrt`, `\vec`, `\overrightarrow`, `\int`, `\Delta`...) lẫn biểu thức Toán/Lý/Hóa viết thường (`CH3COOC2H5`, `H2SO4`, `véc-tơ chỉ phương u =`, `2√2`, `10^-6`).
     - Android Flutter (`math_formula_text.dart`): Nâng cấp bộ phân tích ngoặc nhọn lồng nhau, vẽ phân số 2 tầng, căn thức có gạch ngang đỉnh, mũi tên vectơ và chỉ số dưới Hóa học trên toàn bộ đề, đáp án A/B/C/D, mệnh đề Đúng/Sai và lời giải; bọc cuộn `CafeLandscapeGameScreen`.
     - Godot 4.3 Cafe (`cafe_state.gd`, `cafe_main_controller.gd`): Đổi `quiz_modal` sang nền giấy kem – gỗ ấm đồng bộ pixel art và định dạng công thức Toán/Lý/Hóa qua `format_math_chem_vi`.
- **Kiểm thử & Môi trường (`2026-12-08`, Windows 11 + Docker Desktop + Cloudflare Tunnel):**
  - Live HTTPS E2E: `https://mindclock.ieltsoasis.site` (`200 OK`), `/api/v1/health` (`200 OK`), `/godot-cafe/index.wasm` (`200 OK`), `https://web.ieltsoasis.site/api/v1/health` (`200 OK`), `https://api.ieltsoasis.site/v1/health` (`200 OK`), tạo báo thức Web đồng bộ sang Android API + mở câu hỏi `/api/v1/challenges/wake` + tải `.ics` `VALARM` **PASS**.
  - Test tự động: `pytest` **`4/4`** (`ios_web_api`) + **`7/7`** (`api`) · `vitest` **`5/5`** · `vite build` **PASS** · `GODOT_HEADLESS_TEST_PASS` · `flutter analyze` **`0 issues`** · `flutter test` **`185/185 passed`** · `check_task_records.py` **`Task records OK`**.
  - Product APK: `dist/apk/mindclock-release.apk` (`87,098,605` bytes, SHA256 `51EF9AFEC108D73621E914D9A27B50AE2A58BCF2577B3CFCBD5A90A03C89650F`).
- **Rủi ro còn lại:** Máy trạm Windows vừa tạo bản ghi CNAME mới có thể lưu cache DNS âm vài phút (chạy `ipconfig /flushdns` hoặc mở bằng 4G/Safari iPhone là vào ngay `https://mindclock.ieltsoasis.site`).
- **Nhánh & Commit trên `origin/main`:** `main` — commit `f011871` (`f0118713431a85839335cea86cf299a5ffe09d5d`).
- **Điểm tiếp tục chính xác:** Mở `https://mindclock.ieltsoasis.site` trên iPhone Safari (Thêm vào Màn hình chính) và cài `dist/apk/mindclock-release.apk` trên máy Android để trải nghiệm đồng bộ thực tế.
