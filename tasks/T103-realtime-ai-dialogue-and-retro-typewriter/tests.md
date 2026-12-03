# Kế hoạch và kết quả kiểm thử T103

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Pump `RetroTypewriterVietsubBox` ở `320dp`, bước animation từng khung, tap skip và bật `reduceMotion: true` | Chữ xuất hiện tăng dần, chạm skip ra đủ 100%, `reduceMotion: true` ra đủ ngay | `flutter test --no-pub test/t103_realtime_ai_dialogue_and_typewriter_test.dart` | PASS (03/12/2026) |
| TC-02 | AC-02 | Gọi `POST /v1/cafe/npc/dynamic-lines` (cả Gemini mock 200 & fallback 503) trong `test_cafe_npc_gemini.py` | Trả về đủ `linesByScenario`, từng dòng `<= 44` ký tự, đúng xưng hô NPC | `services/api/.venv/Scripts/python.exe -m pytest -q tests/test_cafe_npc_gemini.py` | PASS 4/4 (03/12/2026) |
| TC-03 | AC-03 | Mở `CafeNpcDialogueDialog` với `_DelayedDynamicNpcGateway`, bấm Hỏi | Thấy ngay starter `0ms` chuẩn vai trong khi chờ `Completer`, hoàn tất thay mượt bằng kết quả AI thật | `flutter test --no-pub test/t103_realtime_ai_dialogue_and_typewriter_test.dart` | PASS (03/12/2026) |
| TC-04 | AC-04 | Prewarm & lấy thoại từ `CafeRealtimeDialogueService` + render `CafeQuestAndPactPanel` | Khác biến thể liên tiếp, cache prewarm không gọi trùng, `CafeQuestAndPactPanel` dùng `RetroTypewriterVietsubBox` | `flutter test --no-pub -j 1` + `flutter analyze --no-pub` | PASS 234/234 tests, 0 analyze issues (03/12/2026) |
