# Kế hoạch và kết quả kiểm thử — T145

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01, AC-02, AC-03 | Quét regex UI string toàn codebase (`app/lib/`, `game_godot/scripts/`, `services/api/app/`) | 0 chuỗi khoe công nghệ (`Gemini AI`, `VNHSGE`, `QĐ 764`, `16-Bit`, `AI Vision`, `Mức:`) hiển thị tới học sinh | Python regex scan `2026-12-05` | PASS (chỉ còn comment nội bộ / dev self-host override `app_settings_screen.dart:306`) |
| TC-02 | AC-02, AC-03 | Chạy `flutter analyze --no-pub` + 12 suite `flutter test` (`t097`, `t132`, `t136`, `t137`, `t138`, `t140`, `t141`, `t142`, `timetable_ocr*`, `onboarding_plan*`, `community_friends*`, `study_focus_local_test`) | 0 lint issues, 100% test mục tiêu pass | Windows `2026-12-05` | PASS `0 issues`, `38/38 passed` |
| TC-03 | AC-01, AC-02 | Chạy `node --check services/api/app/web/portal.js` & `pytest` cho `T132`, `T135`, `T136`, `T138`, `T140`, `T142` | Cú pháp JS sạch, 100% test backend liên quan pass | Windows `.venv` `2026-12-05` | PASS JS OK; `pytest` `14/14 passed` |
| TC-04 | AC-01, AC-02 | Chạy `python scripts/build_godot_cafe.py` & kiểm tra live container `api-api-1` (`POST /v1/exams/generate-practice`) | Godot headless pass, WebGL2 export & badge live sạch | Godot 4.3 + Docker `2026-12-05` | PASS `GODOT_HEADLESS_TEST_PASS` (`43.33 MB`), live `scopeBadgeVi: Hóa 12 • Hợp chất chứa Nitrogen` |
| TC-05 | AC-01 | Chạy `python scripts/check_docs_links.py` & `python scripts/check_task_records.py` | Liên kết docs & hồ sơ task hợp lệ | Python `2026-12-05` | PASS `1122 Markdown files`, `Task records OK` |
