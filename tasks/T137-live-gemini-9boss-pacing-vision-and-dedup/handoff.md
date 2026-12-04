# Bàn giao nhiệm vụ — T137

- **Trạng thái cuối:** `done`
- **Tóm tắt thay đổi chính:**
  1. **Kích hoạt Live Gemini 3 Flash Pipeline:** Chuyển cấu hình model mặc định tại `services/api/app/config.py`, `services/api/.env.example`, `services/api/app/services/gemini_service.py` và `services/api/app/services/question_generator.py` sang chuỗi failover 3 tầng **`gemini-3-flash-preview` → `gemini-3.5-flash-lite` → `gemini-flash-lite-latest`** (`maxOutputTokens=4096`, `thinkingLevel: low`) và bật mặc định `prefer_live_gemini = True` khi có API key.
  2. **Mở khóa đầy đủ 9+ Boss môn học THPT:** Tạo `services/api/app/services/boss_arena_service.py` + endpoints `GET /v1/bosses/roster`, `POST /v1/bosses/encounter`; bật `hasApprovedQuestions: true` cho đủ 9+ môn trong `subject_catalog.dart`; tách sprite riêng cho từng Boss trên Godot 4.3 (`Sân Boss 9 Môn`, `cafe_state.gd`, `cafe_main_controller.gd`), Flutter (`cafe_playable_roster.dart`, `cafe_in_game_overlays.dart`) và Web (`portal.js`), xóa triệt để việc gán trùng `boss-ngu-phap` của Tiếng Anh.
  3. **Đồng bộ tiến độ thực năm học `2026–2027` & tỷ lệ `60% / 40%`:** Tự động nâng tuần học cho `SubjectMemory` hiện hữu trong `subject_memory_service.py` và gỡ chuỗi cứng `'Tính đơn điệu của hàm số'` trong `morning_question_selector.dart` (ngày `05/12/2026` = Tuần 14 HK1 -> Toán 12 lên chương **`Vectơ và hệ tọa độ trong không gian Oxyz`**); phân bổ `60%` tuần hiện tại + `40%` ôn tập ngắt quãng / chuyên đề hay sai (`select_60_40_topic_plan`).
  4. **Cấu trúc QĐ 764, Thang độ khó Anti-Triviality, Chấm ảnh viết tay AI Vision & Chống trùng `100%`:** Bổ sung `compute_challenge_difficulty_tier` + `validate_anti_triviality`; thêm nút **Chụp ảnh bài giải viết tay (AI Vision chấm)** trên RAM cho Phần III tại `diagnostic_practice_sheet.dart` (`grade_handwritten_solution_with_vision`, 0% lưu ảnh thô); lưu chữ ký `exactHash` + `skeletonHash` + `embedding64` vào `user_question_history` (khóa `allow read, write: if false;` trên `firestore.rules` qua `firestore-rules-author`).
- **Kết quả kiểm thử (`05/12/2026`, Windows 11 / Python 3.13 / Flutter / Godot 4.3 / JDK 21):**
  - `firebase deploy --only firestore:rules --dry-run --non-interactive --project mindclock`: **`firestore.rules compiled successfully`**.
  - `pytest` (`test_t135`, `test_t136`, `test_t137`): **`23 passed`**.
  - Live Gemini API probe (`TOAN` Oxyz Tuần 14 & Boss `TIN_HOC` Lv.5): **`HTTP 200`, `AI_GEN=True`**.
  - `flutter analyze --no-pub`: **`0 issues`** · `flutter test --no-pub`: **`14/14 PASS`** (`morning_question_selector_test.dart`, `onboarding_plan_draft_test.dart`, `t136`, `t137`).
  - `python scripts/build_godot_cafe.py`: **`GODOT_HEADLESS_TEST_PASS`** + WebGL2 **`43.13 MB`** + 2 ảnh OpenGL 3.3 (`t137_01..02.png`).
  - `.\gradlew.bat :app:testDebugUnitTest --no-daemon`: **`BUILD SUCCESSFUL`**.
  - `dist/apk/mindclock-release.apk`: **`89,034,450` bytes (`84.9 MB`)**, SHA256 **`7A4BB182689A4000C6BA5F48556348E6766730CC738658ADDCDA1DCB9ED33FCB`**.
- **Rủi ro / Giới hạn trung thực:**
  - Cần `git pull`, cập nhật `GEMINI_PRIMARY_MODEL=gemini-3-flash-preview` + `GEMINI_FALLBACK_MODEL=gemini-3.5-flash-lite` trong `.env` trên VPS `api.ieltsoasis.site` và restart container `api` để mở live endpoints `/v1/bosses/*` trên domain thật.
  - Cloud Firestore database trên dự án Firebase `mindclock` chưa tạo GCP region (hiện đang vận hành đầy đủ trên SQLAlchemy PostgreSQL/SQLite mirror của `FirestoreBankStore`).
- **Git đồng bộ:** Nhánh `main`, commit chính `8a9d03f` đã push và xác minh trên `origin/main`.
- **Điểm tiếp tục chính xác:** Kéo commit `T137` lên VPS `api.ieltsoasis.site`, cập nhật biến môi trường `GEMINI_PRIMARY_MODEL=gemini-3-flash-preview` rồi kiểm tra trực tuyến `/v1/bosses/roster`, `/v1/bosses/encounter` và cài `dist/apk/mindclock-release.apk` trên thiết bị Android thật để nghiệm thu chụp ảnh viết tay Phần III QĐ 764.
