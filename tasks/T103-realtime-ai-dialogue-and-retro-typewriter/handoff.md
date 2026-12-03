# Bàn giao nhiệm vụ T103

- **Trạng thái cuối:** `done`
- **Đã làm:** Hoàn thành `RetroTypewriterVietsubBox` (SNES/GBA typewriter VSync `AnimationController` + Tap-to-Reveal + `Reduce Motion`), `CafeRealtimeDialogueService` (`0ms Instant Speculative Starter` + `Pre-warm AI Pool` xoay vòng không lặp câu liền kề), và endpoint FastAPI `POST /v1/cafe/npc/dynamic-lines`.
- **File/code/docs thay đổi:** `services/api/app/{schemas.py,services/gemini_service.py,routes/v1.py}`, `services/api/tests/test_cafe_npc_gemini.py`, `app/lib/domain/services/{cafe_npc_gateway.dart,cafe_realtime_dialogue_service.dart}`, `app/lib/data/{debug/debug_fixture_cafe_npc_gateway.dart,repositories/remote_cafe_npc_gateway.dart}`, `app/lib/ui/features/cafe/views/{retro_typewriter_vietsub_box.dart,cafe_npc_dialogue_sheet.dart,cafe_quest_and_pact_sheet.dart,cafe_playable_canvas.dart,cafe_hub_screen.dart}`, `app/test/t103_realtime_ai_dialogue_and_typewriter_test.dart`, `docs/02-engineering/16-logic-di-chuyen-va-tinh-cach-14-npc-cafe.md`, `docs/00-start/01-hien-trang.md`.
- **Test đã chạy:**
  - `services/api/.venv/Scripts/python.exe -m pytest -q tests/test_cafe_npc_gemini.py`: `4 passed, 0 failed` (`03/12/2026`).
  - `flutter analyze --no-pub`: `0 issues` (`03/12/2026`).
  - `flutter test --no-pub -j 1`: `234/234 PASS, 0 failed` (`03/12/2026`).
  - `python scripts/check_docs_links.py`: `PASS 873 Markdown files`; `python scripts/check_task_records.py`: OK.
- **Test chưa chạy/giới hạn:** Chưa test live Gemini key thật qua mạng và chưa chạy APK trên thiết bị Android vật lý.
- **Rủi ro còn lại:** Endpoint `/v1/cafe/npc/dynamic-lines` fallback sạch về đa biến thể offline khi chưa đăng nhập hoặc 503; không chứa API key ở client.
- **Điểm tiếp tục chính xác:** Mở rộng sinh/đóng gói sprite animation còn thiếu (ví dụ Ông Hòa, Boss Ngữ Pháp, maps 2D) trong `T104` hoặc build chạy thử Android vật lý kết nối backend có `GEMINI_API_KEY`.
- **Git:** Commit code & docs `d5e4875` đã push lên `origin/main` (`https://github.com/Wothing0406/MindClock.git`).
