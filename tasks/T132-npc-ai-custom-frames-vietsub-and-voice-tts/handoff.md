# Bàn giao nhiệm vụ — T132

- **Trạng thái cuối:** `done`
- **Thay đổi chính:**
  1. **Online-First Toàn App & Game Cafe (Chỉ Báo Thức Có Offline Backup):**
     - `WelcomeScreen`, `MindClockShellScreen`, `CafeHubScreen`, `CafeLandscapeGameScreen`, `GodotCafeFullscreenHost`, `PersonalApiClient`: mặc định kết nối máy chủ trực tuyến `https://api.ieltsoasis.site`, chặn vào `Game Cafe` khi chưa đăng nhập trên production (`cafe-online-auth-gate`), truyền thực `apiBaseUrl` + `authToken` + `userId` vào Godot 4.3.
     - `PersonalFlowViewModel.startSession`: chỉ cho phép Báo thức Sáng (`_activeAlarmId != null`) fallback sang câu hỏi ngoại tuyến khi mất mạng; luyện đề thủ công báo rõ yêu cầu kết nối mạng.
     - `game_godot/scripts/cafe_state.gd`: gỡ bỏ hoàn toàn bot người chơi giả offline (`_seed_default_channel_peers`), tự kết nối lại `WS /v1/cafe/ws/{channel_id}` mỗi `3s`, đồng bộ `/v1/cafe/channels` + `/v1/wallet/*` và rút câu hỏi Boss trực tuyến từ `/v1/challenges/next`.
  2. **Khung Asset UI Vẽ Thật + Hội Thoại 14 NPC Sống Động & Giọng Đọc TTS:**
     - Gắn trực tiếp `StyleBoxTexture` cho `dialogue-box-frame.png`, `menu-order-board-frame.png`, `order-card-frame.png` (chữ nâu espresso sắc nét), `boss-hud-frame.png`, `stage-clear-frame.png`, `victory-banner-frame.png`.
     - Xây dựng `services/api/app/services/npc_dialogue_enhancer.py` & nâng cấp `gemini_service.py` (`maxOutputTokens=900`, `temperature=0.65`, nối mạch `recentTurns`): 14 NPC trả lời tự nhiên theo tính cách riêng và 26+ chuyên đề THPT GDPT 2018 / tâm lý học sinh; hỗ trợ `includeAudio` (`audioWavBase64` / Android `vi-VN` TTS) và nút `Hỏi bằng Mic`.
     - Viết lại `game_godot/scripts/npc_actor.gd` với FSM đi dạo đa điểm, dừng làm việc, xoay mặt chào khi người chơi lại gần và bật bong bóng suy nghĩ trên đầu (`-138px`, không đè `NameTag`).
- **Bằng chứng kiểm thử (`04/12/2026`, Windows 11):**
  - `python scripts/build_godot_cafe.py`: `AUTHOR_SCENES_OK` + `GODOT_HEADLESS_TEST_PASS` + `GODOT_WEB_EXPORT_READY total_mb=43.09`.
  - `pytest services/api/tests/test_t1*.py -q`: **`15 passed`**.
  - `flutter analyze --no-pub`: **`No issues found!`**.
  - `flutter test --no-pub --concurrency=1` (`t132`, `t131`, `t130`, `t129`, `t128`, `t100`, `t096`): **`15/15 passed`**.
  - Ảnh render OpenGL 3.3 thực tế: `t132_01..04.png` đã soi trực tiếp 2 vòng.
  - Bản đóng gói Android Release: `dist/apk/mindclock-release.apk` (`87,661,976` bytes / `83.6 MB`, SHA256 `2387EE55E8111239EC451CB6B43B7F4876A01DE99D9CAB32CC782A171576D564`).
- **Rủi ro & Giới hạn thực tế:**
  - Container backend trên VPS `https://api.ieltsoasis.site` cần chạy `git pull && docker compose up -d --build` (kèm `alembic upgrade head` cho `0013_shared_wallet_and_break_tickets`) để phục vụ các route mới `/v1/wallet/*`, `/v1/cafe/channels`, `WS /v1/cafe/ws/{channel_id}` và bộ hội thoại `npc_dialogue_enhancer.py` trên internet thật.
  - Cần cài `dist/apk/mindclock-release.apk` lên điện thoại Android vật lý để kiểm tra thực tế quyền `RECORD_AUDIO` của Mic Bàn học, giọng đọc `TextToSpeech` `vi-VN` và chuông báo thức chống vuốt tắt `10s` ngoài màn hình khóa OEM.
- **Điểm tiếp tục chính xác:** Pull code mới trên VPS `api.ieltsoasis.site` -> rebuild container FastAPI + chạy migration `0013` -> cài `dist/apk/mindclock-release.apk` lên máy Android thật để smoke-test nhiều người vào chung Kênh Quán `#01` và trò chuyện giọng nói với NPC.
