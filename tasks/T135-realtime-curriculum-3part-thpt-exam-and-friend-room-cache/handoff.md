# Bàn giao nhiệm vụ — T135

- **Trạng thái cuối:** `done`
- **Thay đổi chính:**
  - **Backend (`services/api/app/services/morning_deck_service.py`, `cafe_world_hub.py`, `schemas.py`, `routes/v1.py`):**
    - Bổ sung `get_realtime_curriculum_focus(grade_band, month)` ánh xạ đúng tiến độ Tháng 12 (`Vectơ trong không gian, Hệ trục tọa độ Oxyz & Mẫu số liệu ghép nhóm` cho Lớp 12), xóa sạch câu tiệm cận 1 bước, ép `difficultyBand >= 3` cho chuyên đề cũ ôn lại, và sinh trọn vẹn đề 3 Phần (`mcq`, `true_false_4` 4 mệnh đề `a,b,c,d`, `short_answer`).
    - Hỗ trợ Mã Phòng bạn bè (`MC-XXXX` -> `room_MCXXXX`), tự trả `hostZone` để đồng bộ khu vực phòng học, dọn ghost peers theo TTL và mở endpoint `POST /v1/cafe/rooms/{channel_id}/clear-cache`.
  - **Flutter & Android (`diagnostic_question_bank.dart`, `solo_training_question_bank.dart`, `diagnostic_practice_sheet.dart`, `today_screen.dart`, `godot_cafe_fullscreen_host.dart`, `GodotCafePlatformView.kt`):**
    - Nâng cấp ngân hàng câu hỏi và giao diện Đề chuẩn THPT 3 Phần rõ chữ (`PHẦN I` · `PHẦN II` chấm `0,1/0,25/0,5/1,0đ` · `PHẦN III` Trả lời ngắn), nối `copyRoomCode` vào Clipboard và `clearRoomCache` (`webView.clearCache(true)`).
  - **Godot 4.3 (`game_godot/scripts/cafe_state.gd`, `cafe_main_controller.gd`, `tests/test_cafe_headless.gd`):**
    - Nâng cấp `quiz_modal` hiển thị đủ 3 Phần rõ chữ, thêm nút `Mời Bạn & Cache` mở `room_cache_modal` (`#MC-XXXX` + tự đồng bộ `hostZone` + `Xóa Cache Phòng & Làm Mới Kết Nối`), xuất gói WebGL2 `43.12 MB`.
- **Kiểm chứng thực tế (`05/12/2026`, Windows 11):**
  - `services\api\.venv\Scripts\python.exe -m pytest services/api/tests/test_t13*.py -q`: **`15 passed`**.
  - `python scripts/build_godot_cafe.py`: **`GODOT_HEADLESS_TEST_PASS coins=40 practiced=3 room=MC-8899 zone=group-study-room`** + 4 ảnh OpenGL 3.3 (`t135_01..04.png`).
  - `flutter analyze --no-pub`: **`0 issues`** · `flutter test --no-pub` (`t128..t135`): **`11 passed`** · `gradlew :app:testDebugUnitTest`: **`BUILD SUCCESSFUL`**.
  - Release APK: `dist/apk/mindclock-release.apk` (`88,792,398` bytes / `84.7 MB`, SHA256 `6E244621D54B6575A3238BEA51FCDFD909E638ED74B1F9DA39860D1FFC386088`).
- **Rủi ro & Điểm tiếp tục chính xác:**
  - Cần `git pull` & restart container `api` trên VPS `api.ieltsoasis.site` để mở live endpoint `POST /v1/cafe/rooms/{channel_id}/clear-cache` và đề 3 phần mới trên môi trường server thực; đồng thời chờ người dùng xác nhận `"deploy"` nếu muốn đẩy `remote_config.json` của `T134` lên Firebase Remote Config.

- **Git Commit & Remote:** Nhánh `main`, commit `e6cc563` (đã push lên `origin/main`).
