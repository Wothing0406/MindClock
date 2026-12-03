# T103 — Thoại AI Realtime Zero-Delay & Animation Vietsub Game Cổ Chiếu Chữ Từ Từ

- **Trạng thái:** `done`
- **Mục tiêu:** Thay lời thoại tĩnh lặp lại bằng cơ chế sinh thoại AI đa dạng, **0ms không delay** (`Pre-warm AI Pool` + `Instant Speculative Roleplay Line`), kết hợp **hiệu ứng Typewriter game RPG cổ (`RetroTypewriterVietsubBox`)** chiếu chữ từ từ (`<= 44` ký tự/dòng, tối đa 2 dòng, chạm để hiện hết ngay, tôn trọng `Reduce Motion`) trên cả `CafeNpcDialogueDialog` lẫn `CafeQuestAndPactPanel`.
- **Nguồn yêu cầu:** Yêu cầu người dùng (03/12/2026): thay lời thoại cố định bằng AI sinh thoại realtime hợp lý không bị delay và animation Vietsub kiểu game cổ chiếu ra từ từ.
- **Chủ sở hữu/reviewer:** MindClock Team
- **Phạm vi file dự kiến:**
  - `services/api/app/schemas.py`
  - `services/api/app/services/gemini_service.py`
  - `services/api/app/routes/v1.py`
  - `services/api/tests/test_cafe_npc_gemini.py`
  - `app/lib/domain/services/cafe_npc_gateway.dart`
  - `app/lib/data/debug/debug_fixture_cafe_npc_gateway.dart`
  - `app/lib/data/repositories/remote_cafe_npc_gateway.dart`
  - `app/lib/domain/services/cafe_realtime_dialogue_service.dart`
  - `app/lib/ui/features/cafe/views/retro_typewriter_vietsub_box.dart`
  - `app/lib/ui/features/cafe/views/cafe_npc_dialogue_sheet.dart`
  - `app/lib/ui/features/cafe/views/cafe_quest_and_pact_sheet.dart`
  - `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`
  - `app/lib/ui/features/cafe/views/cafe_hub_screen.dart`
  - `app/test/t103_realtime_ai_dialogue_and_typewriter_test.dart`
  - `docs/02-engineering/16-logic-di-chuyen-va-tinh-cach-14-npc-cafe.md`
  - `docs/00-start/01-hien-trang.md`
- **Liên quan:** `T100`, `T101`, `T102`.
- **Source refs đã đọc:** `services/api/app/routes/v1.py`, `services/api/app/schemas.py`, `services/api/app/services/gemini_service.py`, `app/lib/data/repositories/remote_cafe_npc_gateway.dart`.
- **Điểm tiếp tục:** Đã hoàn tất `T103` (`d5e4875` trên `origin/main`). Nhánh tiếp theo có thể sinh/đồng bộ các sprite animation còn thiếu ở `T104` hoặc test trên thiết bị Android thật.

## Cổng trước coding

- [x] Đã đọc backend `/v1/cafe/npc/ask` & `RemoteCafeNpcGateway`.
- [x] Đảm bảo không làm gãy `TestWidgets` `pumpAndSettle()` (dùng `AnimationController` theo VSync hoàn tất đúng duration & `dispose()` sạch, có `reduceMotion` / `MediaQuery.disableAnimations` fallback).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` ghi lệnh & kết quả thực.
- [x] Docs chuẩn cập nhật.
- [x] `handoff.md` ghi SHA push xác minh.
