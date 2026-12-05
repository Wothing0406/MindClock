# Bàn giao — T140

- **Trạng thái:** `done`
- **Git đồng bộ:** Nhánh `main`, commit `5c3f0d0` (đã xác minh trên `origin/main`).
- **Thay đổi chính:**
  1. **Native Android HTTP Bridge & Live Gemini Song Song:** `GodotCafePlatformView.kt` (`@JavascriptInterface postBackendJson` qua `HttpURLConnection`, miễn nhiễm chặn preflight CORS `HTTP 400` trên `https://cafe.mindclock.local`), `services/api/app/config.py`, `services/api/app/routes/v1.py` (`/v1/cafe/npc/ask-guest`, `/v1/exams/generate-practice`), `services/api/app/schemas.py`, `services/api/app/services/question_generator.py` (`ThreadPoolExecutor` chạy song song 3 câu trên `gemini-flash-lite-latest` / `gemini-3.5-flash-lite` / `gemini-3-flash-preview`).
  2. **Chỉ mục Khuôn mẫu `VNHSGE` (`17.054` mục / 9 môn) + Đa chuyên đề động:** `services/api/app/data/vnhsge_blueprint_index.json` (`neverServeVerbatim: true`), `services/api/app/services/vnhsge_dynamic_backup.py`, `app/lib/domain/services/diagnostic_question_bank.dart`, `app/lib/ui/features/guest_shell/views/diagnostic_practice_sheet.dart`, `game_godot/scripts/cafe_state.gd`, `game_godot/scripts/cafe_main_controller.gd` (xoay vòng đa chương, trộn A/B/C/D, gắn nhãn `Nguồn` và nút `Sinh Đề Mới`).
  3. **Dọn thoáng `Sảnh Quán` & Tách `Phòng Solo` 2 chế độ:** Gỡ prop/bàn đồng hồ thừa ở `cafe-main`; cô lập `solo-study-room` (`0` remote peers, ẩn chat chung & nút Mic) với 2 tab **Học Ngắt Quãng (`25p/5p`)** và **Học Chuyên Sâu (`45p · 60p · 90p` khóa 1 chuyên đề)**.
- **Kiểm thử & Đóng gói (`05/12/2026`, Windows 11 / Python 3.12 / Flutter / Godot 4.3):**
  - `pytest` (`test_t13*.py` + `test_t140_live_gemini_vnhsge_and_solo_modes.py`): **`28 passed`**.
  - `flutter analyze --no-pub`: **`0 issues`** · `flutter test` (`t140`, `t135`, `t136`): **`6/6 PASS`**.
  - `python scripts/build_godot_cafe.py`: **`GODOT_HEADLESS_TEST_PASS`** + WebGL2 `43.32 MB` + 6 ảnh OpenGL 3.3 (`t140_01..06.png`).
  - Gradle `:app:testDebugUnitTest`: **`BUILD SUCCESSFUL`**.
  - Product APK: `dist/apk/mindclock-release.apk` (`89,561,203` bytes / `85.4 MB`, SHA256 `88223E8B57A3F1CEF7AAB38D84E4D7AC4FF34546E033434614B909BC061E867E`).
- **Rủi ro & Lưu ý trung thực:**
  - `GEMINI_API_KEY` chỉ lưu tại `services/api/.env` cục bộ (gitignored, `0%` lộ trong git hay APK). Cần SSH lên VPS `api.ieltsoasis.site` chạy `git pull origin main`, cập nhật `GEMINI_API_KEY` trong `services/api/.env` và `docker compose up -d --build api` để mở nhánh sinh đề song song mới nhất trên server từ xa.
- **Điểm tiếp tục chính xác:** Cài đặt `dist/apk/mindclock-release.apk` lên thiết bị Android vật lý để trải nghiệm thực tế, hoặc cập nhật container `api` trên VPS `api.ieltsoasis.site`.
