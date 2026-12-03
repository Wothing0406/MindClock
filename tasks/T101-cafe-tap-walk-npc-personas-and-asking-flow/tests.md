# Kế hoạch và kết quả kiểm thử T101

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Test `stepTowards`, `findNpcNearPoint` và tap trực tiếp lên vị trí `Minh Barista` ở `CafePlayableStageCard` | Auto-walk qua vật cản tới tầm `talkReach` rồi mở `CafeNpcDialogueDialog` | `flutter test --no-pub -j 1` (Windows, `03/12/2026`) | **PASS** (03/12/2026) |
| TC-02 | AC-02 | Đứng cạnh khu vực Quầy Barista (`nearbyInteraction`) và bấm nút `cafe-interact-zone-button` | Hiện nút tương tác khu vực đúng nhãn & gọi callback | `flutter test --no-pub -j 1` (Windows, `03/12/2026`) | **PASS** (03/12/2026) |
| TC-03 | AC-03 | Mở `CafeNpcDialogueDialog` với `Ms. Vy` ở `320x760`, bấm `Đính kèm ảnh đề` và gửi câu hỏi | Hiện thẻ Tính cách (`chị – em`), không overflow 320dp, đính kèm & gửi được ảnh/câu hỏi | `flutter test --no-pub -j 1` (Windows, `03/12/2026`) | **PASS** (03/12/2026) |
| TC-04 | AC-04 | Hỏi đủ **14/14 NPC** ở `DebugFixtureCafeNpcGateway` + kiểm tra 14/14 NPC `_fallback_result` & `system_prompt` ở `services/api/tests/test_cafe_npc_gemini.py` | Tất cả 14 NPC có câu trả lời đặc thù riêng, `Ms. Vy` xưng `chị – em`, phân biệt được intent & pixel line `<= 44..46` ký tự | `.venv/Scripts/python.exe -m pytest -q tests/test_cafe_npc_gemini.py` & `flutter test --no-pub -j 1` | **PASS** (`3/3` pytest + `228/228` Flutter, 03/12/2026) |
