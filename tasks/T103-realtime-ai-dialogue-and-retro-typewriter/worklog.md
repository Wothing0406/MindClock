# Nhật ký thực hiện và vòng sửa T103

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-03 | Khởi tạo `T103` sau `T102` | Thoại Khế ước & NPC còn hiện tĩnh đồng loạt, chờ Gemini có thể bị delay 1.5–4s | Thiết kế `RetroTypewriterVietsubBox` + `CafeRealtimeDialogueService` + `/v1/cafe/npc/dynamic-lines` | Chưa chạy | Thực hiện Bước 1–2 |
| 2 / 2026-12-03 | Tích hợp backend + Flutter | `GeminiService` dùng `has_gemini_key` thay `_configured`; `prewarmScenarios` kiểm tra `_warmedKeys`; `RetroTypewriterVietsubBox` dùng `Timer.periodic` làm `pumpAndSettle()` dừng ở ký tự thứ 4 trên `T097` | Sửa sang `AnimationController` theo VSync và tách `▼` khỏi chuỗi `Text` line gốc | `pytest` 4/4, `flutter analyze` 0 issues, `flutter test -j 1` **234/234 PASS**, `check_docs_links` **873 PASS**, `check_task_records` OK | Commit & push `origin/main`, cập nhật SHA `handoff.md` |
