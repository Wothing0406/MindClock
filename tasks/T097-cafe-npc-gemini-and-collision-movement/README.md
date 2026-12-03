# T097 — V2-05/V2-04 Kernel: Gemini AI cho 14 NPC Quán Cafe & Logic Di chuyển chống cấn góc 2D

- **Trạng thái:** `in_progress`
- **Mục tiêu:**
  1. Tích hợp Gemini AI thật trên FastAPI backend (`GET /v1/cafe/npcs`, `POST /v1/cafe/npc/ask`) cho toàn bộ 14 NPC Quán Cafe (4 điều phối + 10 chuyên môn THPT/ĐGNL) giữ đúng nhân cách, giọng văn `speechRegister`, adapter `EduSkills-VN`, Vietsub 2 dòng pixel (`<= 46` ký tự/dòng), biểu cảm/cử chỉ gợi ý và fallback offline/429 an toàn.
  2. Xây dựng nhân vật lý 2D `CafeMovementEngine` dùng dữ liệu map thật (`cafe-main`, `solo-study-room`, `group-study-room`, `boss-arena`): Foot-Hitbox, tách trục X/Y, trượt góc chống cấn (`cornerSlideTolerancePx`), solid NPC collider, báo cáo vật cản đang chặn/trượt (`blockedByIds`), chuyển cổng theo hướng ý định (`travelDirection`), kèm sân Quán Cafe 2D tương tác thử được ngay trong tab `Quán Cafe` trên Flutter (Joystick/D-pad, toggle hiện vùng chặn/hitbox, chạm NPC mở thoại hỏi bài Gemini AI).
- **Nguồn yêu cầu:** Yêu cầu người dùng hiện tại (`2026-12-03`): tích hợp Gemini cho các NPC và làm rõ logic chặn/trượt khi di chuyển để nhân vật không bị cấn góc trong game.
- **Chủ sở hữu/reviewer:** Backend AI + Game Physics / Flutter Agent.
- **Phạm vi file dự kiến:**
  - `services/api/app/services/cafe_npc_catalog.py` (mới)
  - `services/api/app/services/gemini_service.py` (`ask_cafe_npc`)
  - `services/api/app/schemas.py`, `services/api/app/routes/v1.py` (`/v1/cafe/npcs`, `/v1/cafe/npc/ask`)
  - `services/api/tests/test_cafe_npc_gemini.py` (mới)
  - `app/lib/domain/cafe/cafe_map_spec.dart`, `app/lib/domain/cafe/cafe_movement_engine.dart`, `app/lib/domain/models/cafe_npc_models.dart`, `app/lib/domain/services/cafe_npc_gateway.dart` (mới)
  - `app/lib/data/repositories/remote_cafe_npc_gateway.dart`, `app/lib/data/debug/debug_fixture_cafe_npc_gateway.dart` (mới)
  - `app/lib/ui/features/cafe/views/{cafe_hub_screen.dart,cafe_playable_canvas.dart,cafe_npc_dialogue_sheet.dart}`
  - `app/lib/ui/features/guest_shell/views/mindclock_shell_screen.dart`, `app/lib/app.dart`
  - `app/test/t097_cafe_npc_gemini_and_collision_test.dart` (mới)
- **Liên quan:** Nối tiếp `T096 (V2-01)`; chuẩn bị contract vật lý cho `V2-04` (Unity 2D) và API NPC cho `V2-05`.
- **Source refs đã đọc:** `AGENTS.md §3`, `docs/01-product/14-tai-cau-truc-cafe-2d-va-popup-bao-thuc.md §4`, `docs/02-engineering/14-kien-truc-unity-bridge-websocket-va-livekit.md §4`, `docs/04-game/06-cafe-pixel-2d-boss-pvp-va-unity-gdd.md §1–2, §6`, `assets/cafe_v2/npc_ai_config.json`, `assets/cafe_v2/maps/*/runtime/map-bundle.json`, `services/api/app/services/gemini_service.py`, `services/api/app/routes/v1.py §2275-2342`.
- **Điểm tiếp tục:** Triển khai từng bước theo `plan.md`, chạy `pytest` + `flutter analyze` + `flutter test` và kiểm tra trực tiếp logic chống cấn + hỏi NPC Gemini.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan, config NPC/map thật và backend `GeminiService` / `v1.py`.
- [x] Đã khóa phạm vi dọc trong `plan.md`, không rò rỉ key Gemini xuống client.
- [x] `spec.md`, `plan.md`, `tests.md` có AC ↔ TC rõ ràng.

## Cổng kết thúc

- [ ] Acceptance trong `spec.md` đạt và có bằng chứng chạy thực tế.
- [ ] Các bước `plan.md` đã đánh dấu thật.
- [ ] `tests.md` ghi đủ lệnh và kết quả `pytest` + `flutter test`.
- [ ] `docs/00-start/01-hien-trang.md` được cập nhật nếu xong.
- [ ] `handoff.md` nêu cách kiểm tra, giới hạn, SHA commit/push.
