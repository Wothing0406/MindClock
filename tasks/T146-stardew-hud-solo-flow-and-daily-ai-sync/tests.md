# Kế hoạch và kết quả kiểm thử T146

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Gọi `start_solo_focus_from_ui(25, "spaced_pomodoro")` | `focus_room_panel.visible == false`, Stardew clock card cập nhật đếm giờ | Godot 4.3 headless (`test_cafe_headless.gd`) | **PASS** (`GODOT_HEADLESS_TEST_PASS coins=35 practiced=9`) — `2026-12-05` |
| TC-02 | AC-02 | Bấm `Tạm dừng` -> trả lời sai -> chọn làm phiền / trả 5 Xu | NPC đi tới gần bàn, mở 1 câu `break_check`, mất `-5 Xu` hoặc bật `is_annoying_player` (`0` mất EXP) | Godot 4.3 headless (`test_cafe_headless.gd`) | **PASS** — `2026-12-05` |
| TC-03 | AC-03 | Kiểm tra `top_nav_bar` / `stardew_hud_panel` / `bottom_hotbar` + ảnh OpenGL 3.3 | Thanh đỉnh dài bị thay bằng góc phải Stardew + góc trái Room + đáy Hotbar gọn, không chồng `boss_hud` | Godot 4.3 headless + OpenGL 3.3 (`t146_captures_v2`) | **PASS** (`total_mb=43.34`) — `2026-12-05` |
| TC-04 | AC-04 | Ngồi học Solo (`Vector2(640, 342)`) | `NameTag.offset_top == 34.0`, đồng hồ & ly nước lệch `>= 60px` hai bên | Godot 4.3 headless + OpenGL 3.3 | **PASS** — `2026-12-05` |
| TC-05 | AC-05 | Bắn `InputEventScreenTouch` tại `Vector2(238, 520)` | `joy_base_pos` dời về điểm chạm và phát `virtual_joy_vector` | Godot 4.3 headless (`test_cafe_headless.gd`) | **PASS** — `2026-12-05` |
| TC-06 | AC-06 | Gọi `sync_daily_curriculum_with_ai_if_needed` 2 lần cùng ngày + `/v1/exams/generate-practice` | Mock Gemini chỉ được gọi đúng 1 lần trong ngày; JSON không còn `Nhận biết`/`Thông hiểu`/`Vận dụng` | `services/api/.venv/Scripts/python.exe -m pytest tests/test_t1*.py -q` | **37 passed** — `2026-12-05` |
| TC-07 | - | Flutter Analyze & Test (`app/`) + Docker live API | `0 issues`, Docker `api-api-1` live HTTP 200 | `flutter analyze --no-pub`; `flutter test`; `docker compose up -d --build api` | `flutter analyze` **0 issues**; `flutter test` **72/73 passed** (`t133` pre-existing); live `api-api-1` **200 OK** — `2026-12-05` |
