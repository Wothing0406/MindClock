# Bàn giao — T142

- **Trạng thái:** `done`
- **Thay đổi chính:**
  - `services/api/app/{schemas.py, routes/v1.py, services/boss_arena_service.py, services/question_generator.py, services/vnhsge_dynamic_backup.py}`, `services/api/tests/test_t142_boss_batch_generation.py`
  - `app/lib/domain/cafe/boss_question_pool.dart`, `app/lib/ui/features/cafe/views/{cafe_in_game_overlays.dart, cafe_playable_canvas.dart}`, `app/test/t142_boss_no_repeat_batch_and_scope_test.dart`
  - `game_godot/scripts/{cafe_state.gd, cafe_main_controller.gd}`, `game_godot/tests/test_cafe_headless.gd`
- **Kiểm chứng (`05/12/2026`):** `pytest` **14/14**, live `api-api-1` `COUNT=10 AI_GEN=True LIVE_GEMINI=6`, `flutter analyze` `0 issues`, `flutter test` **16/16**, `build_godot_cafe.py` `GODOT_HEADLESS_TEST_PASS` (`43.33 MB`).
- **Điểm tiếp tục chính xác:** Chuyển sang `T143` tái cấu trúc bảng màu game đồng bộ phong cách học tập MindClock trước khi build release APK chung.
