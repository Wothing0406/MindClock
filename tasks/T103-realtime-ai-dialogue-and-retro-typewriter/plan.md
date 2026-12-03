# Kế hoạch thực hiện T103

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Push `T102` handoff SHA & tạo hồ sơ `T103` | `T102` sạch, `T103` spec đầy đủ | [x] |
| 2 | Tạo `RetroTypewriterVietsubBox` + `CafeRealtimeDialogueService` | Typewriter chạy mượt, Tap-to-Reveal, ReduceMotion & 0ms pool | [x] |
| 3 | Thêm `POST /v1/cafe/npc/dynamic-lines` ở FastAPI (`schemas.py`, `gemini_service.py`, `v1.py`), nối `CafeNpcGateway` & gắn vào `CafeNpcDialogueDialog` + `CafeQuestAndPactPanel` + `CafeHubScreen` | Hỏi chậm có starter `0ms`, Khế ước có prewarm AI | [x] |
| 4 | Viết `t103_realtime_ai_dialogue_and_typewriter_test.dart` + mở rộng `test_cafe_npc_gemini.py`, cập nhật docs & chạy full verify | `pytest`, `flutter analyze`, full `flutter test`, `check_docs_links` pass | [x] |
| 5 | Commit & push `T103` lên `origin/main` và ghi SHA vào `handoff.md` | SHA khớp `origin/main` | [ ] |
