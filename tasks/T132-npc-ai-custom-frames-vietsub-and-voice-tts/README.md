# T132 — Chặng 3: Chuyển Đổi Online-First Toàn App/Game (Chỉ Báo Thức Có Offline Backup), Khung Asset UI Vẽ Thật & Nâng Cấp Lời Thoại + FSM 14 NPC AI

- **Trạng thái:** `done`
- **Mục tiêu:** Hoàn thiện **Chặng 3/3** trong kế hoạch `/grill-me` kết hợp yêu cầu Online-First & nâng cấp lời thoại NPC:
  1. **Kiến trúc Online-First Thực Thụ (Chỉ Báo Thức Giữ Offline Backup):**
     - `WelcomeScreen` ưu tiên đăng nhập/đăng ký trực tuyến (`welcome-auth-start`) và tách rõ nhánh phụ `Chỉ đặt Báo thức dự phòng (khi mất mạng)` (`welcome-quick-enter-btn`).
     - `CafeHubScreen` hiển thị cổng đăng nhập trực tuyến (`cafe-online-auth-gate`) khi chưa xác thực trên bản production; truyền `apiBaseUrl` (`https://api.ieltsoasis.site` / self-host), `authToken` (`Bearer JWT`) và `userId` xuống cả `GodotCafeFullscreenHost` dọc & ngang `16:9`.
     - `PersonalFlowViewModel.startSession`: khóa chặt chỉ Báo thức Sáng (`_activeAlarmId != null`) mới dùng câu hỏi dự phòng ngoại tuyến khi mất mạng; luyện đề thủ công báo rõ yêu cầu kết nối máy chủ.
     - `cafe_state.gd`: xóa hoàn toàn bot người chơi giả offline (`_seed_default_channel_peers`), tự động kết nối lại `WS /v1/cafe/ws/{channel_id}` mỗi `3s`, đồng bộ trực tiếp `/v1/cafe/channels`, `/v1/wallet/*` và rút câu hỏi Boss trực tuyến từ `/v1/challenges/next`.
  2. **Sử dụng 100% Khung Asset UI đã vẽ (`StyleBoxTexture` chuẩn biên hoa văn):**
     - `dialogue-box-frame.png` cho Hộp thoại NPC Cố vấn AI.
     - `menu-order-board-frame.png` + `order-card-frame.png` (chữ mực nâu espresso tương phản cao) cho Bảng Thực Đơn Minh Barista.
     - `boss-hud-frame.png` + `stage-clear-frame.png` / `victory-banner-frame.png` cho HUD Đấu Boss & Banner Chiến Thắng Qua Ải.
  3. **NPC Sống Động Không Đứng Đơ + Lời Thoại Giàu Cá Tính Theo 26+ Chuyên Đề THPT & Tâm Lý:**
     - Xây dựng `npc_dialogue_enhancer.py` & nâng cấp `gemini_service.py` (`maxOutputTokens=900`, `temperature=0.65`, lịch sử hội thoại nhiều lượt `recentTurns`): 14 NPC trả lời tự nhiên đúng giọng điệu riêng, phủ 26+ chuyên đề THPT GDPT 2018 (Toán Bayes/Tiệm cận/Oxyz/Tích phân, Lý Khí lý tưởng/Từ thông, Hóa Este/Bảo toàn e, Anh Đảo ngữ/Rút gọn mệnh đề, Văn NLXH 200 chữ, Sinh/Sử/Địa/Tin/ĐGNL) và tâm lý buồn ngủ/mất gốc.
     - Nâng cấp `npc_actor.gd` thành FSM sinh hoạt sống động (đi dạo đa điểm, dừng làm việc, xoay mặt chào khi người chơi lại gần, bật bong bóng suy nghĩ trên đầu không đè NameTag).
     - Hộp thoại NPC có chân dung động `0.86x`, Vietsub typewriter + tiếng blip, 3 chip câu hỏi gợi mở 1 chạm theo từng NPC, nút `Giọng AI: Bật/Tắt` (Gemini TTS WAV / Android `vi-VN` TTS) và nút `Hỏi bằng Mic`.
- **Nguồn yêu cầu:** Kết quả `/grill-me` Chặng 3 & yêu cầu Online-First + cải thiện lời thoại NPC ngày `04/12/2026`.
- **Phạm vi file thực tế:**
  - Task & Docs: `tasks/T132-npc-ai-custom-frames-vietsub-and-voice-tts/*`, `tasks/T131-.../handoff.md`, `docs/00-start/01-hien-trang.md`
  - Build & Asset Sync: `scripts/build_godot_cafe.py`
  - Backend FastAPI: `services/api/app/{schemas.py,routes/v1.py}`, `services/api/app/services/{npc_dialogue_enhancer.py,cafe_npc_catalog.py,gemini_service.py}`, `services/api/app/web/{portal.css,portal.js}`, `services/api/tests/test_t132_npc_vietsub_and_voice_tts.py`
  - Godot 4.3 Engine: `game_godot/scripts/{cafe_state.gd,npc_actor.gd,cafe_main_controller.gd}`, `game_godot/tests/test_cafe_headless.gd`
  - Flutter App: `app/lib/data/services/personal_api_client.dart`, `app/lib/ui/features/guest_shell/views/{welcome_screen.dart,mindclock_shell_screen.dart}`, `app/lib/ui/features/cafe/views/{cafe_hub_screen.dart,cafe_landscape_game_screen.dart,godot_cafe_fullscreen_host.dart}`, `app/lib/ui/features/personal_flow/view_models/personal_flow_view_model.dart`, `app/test/{t132_online_first_and_npc_dialogue_test.dart,study_focus_local_test.dart}`
- **Điểm tiếp tục:** Xem `handoff.md`.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và kiểm tra trực tiếp kích thước/viền các ảnh `.png` khung UI.
- [x] Đã xác định mâu thuẫn/điểm chưa rõ và cập nhật hoặc ghi quyết định.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường; test không chạy có lý do.
- [x] Docs chuẩn/API/schema được cập nhật.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.
