# Kế hoạch thực hiện — T132 (Chặng 3 + Online-First)

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Khởi tạo hồ sơ `T132`, rà soát mã môn thô `TIENG_ANH` và chốt luồng Online-First trên Flutter (`welcome_screen.dart`, `cafe_hub_screen.dart`, `cafe_landscape_game_screen.dart`, `godot_cafe_fullscreen_host.dart`, `personal_flow_view_model.dart`) | `flutter analyze --no-pub` 0 issues | [x] |
| 2 | Xây dựng `npc_dialogue_enhancer.py` (14 cá tính NPC + 26+ chuyên đề THPT GDPT 2018 + tâm lý học sinh + starter prompts + ambient lines), nâng cấp `gemini_service.py` & `POST /v1/cafe/npc/ask` (`includeAudio` -> `audioWavBase64`) | `pytest` (`15 passed`) | [x] |
| 3 | Chuyển `cafe_state.gd` sang Online 100% (0 bot giả offline, auto-reconnect WS, sync `/v1/cafe/channels` & `/v1/wallet/*`, `recentTurns`), nâng cấp `npc_actor.gd` (FSM đi dạo đa điểm + bong bóng thoại trên đầu) và `cafe_main_controller.gd` (khung vẽ thật `StyleBoxTexture`, 3 chip câu hỏi 1 chạm, câu hỏi Boss online) | Godot 4.3 headless test PASS (`GODOT_HEADLESS_TEST_PASS`) | [x] |
| 4 | Xuất WebGL2 (`scripts/build_godot_cafe.py`), chụp & soi trực tiếp 4 ảnh OpenGL (`t132_01..04.png`), tinh chỉnh độ tương phản chữ thực đơn & chân dung NPC, chạy 7 bộ `flutter test --concurrency=1` và xuất `dist/apk/mindclock-release.apk` | Toàn bộ test xanh, ảnh rõ nét 100%, APK xuất chuẩn | [x] |
| 5 | Cập nhật `docs/00-start/01-hien-trang.md`, `tests.md`, `handoff.md`, chạy `check_docs_links.py` + `check_task_records.py`, commit & push `T132` lên `origin/main` | Commit `T132` xuất hiện trên `origin/main` | [x] |
