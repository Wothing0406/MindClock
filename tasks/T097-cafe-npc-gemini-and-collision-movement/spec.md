# Đặc tả nhiệm vụ T097 — Gemini 14 NPC Quán Cafe & Engine Di chuyển / Va chạm 2D

## Vấn đề và kết quả mong muốn

1. Dàn 14 NPC Quán Cafe đã có metadata thiết kế (`assets/cafe_v2/npc_ai_config.json`) và thoại mẫu, nhưng backend chưa có endpoint `/v1/cafe/npcs` và `/v1/cafe/npc/ask` nối vào `GeminiService` để hỏi bài/trò chuyện đúng tính cách từng NPC (*Ông Hòa* hoài cổ `"ta – trò"`, *Anh Khoa IT* ngắn gọn dev, *Ms. Vy* song ngữ...), kèm fallback an toàn khi offline/429.
2. Khi điều khiển nhân vật đi trong Quán Cafe 2D (từ `map-bundle.json`), cần cơ chế va chạm rõ ràng không bị "cấn góc" ở mép bàn/cột/NPC và giải thích được vật cản nào đang chặn/trượt để kiểm thử triệt để trước khi đưa lên bản Unity/Flutter hoàn chỉnh.

## Phạm vi

- **Trong phạm vi:**
  - Backend: Catalog 14 NPC chuẩn + `GeminiService.ask_cafe_npc` + `/v1/cafe/npcs` & `/v1/cafe/npc/ask` (auth required, fallback offline/429, không lộ key, không lưu ảnh học sinh).
  - Flutter Domain Physics: `CafeMapSpec` cho cả 4 bản đồ `cafe-main`, `solo-study-room`, `group-study-room`, `boss-arena`; `CafeMovementEngine` với Foot-Hitbox (`actorRadius = 6`, `ySquash = 0.65`), tách trục X/Y, trượt góc chống cấn (`cornerSlideTolerancePx`), va chạm solid với NPC, cổng portal có `travelDirection` + chống kẹt spawn, và diagnostic report `blockedByIds`.
  - Flutter Playable Cafe 2D View: nhúng sân Quán Cafe 2D điều khiển được bằng Joystick/D-pad ngay trong `CafeHubScreen`, nút toggle `Hiện vùng chặn (Hitbox)` xem tường/bàn/NPC collider + thông báo đang chạm/trượt góc gì, và chạm/đến gần NPC để hỏi bài qua Gemini API (hoặc fallback offline).
- **Ngoài phạm vi:** LiveKit thoại nhóm (`V2-06`), WebSocket nhiều người (`/ws/cafe`, `V2-03`), Unity AAR native build (`V2-04`), kinh tế `Xu Cafe` (`V2-02`).
- **Tài liệu chuẩn:** `AGENTS.md §3`, `docs/02-engineering/14-kien-truc-unity-bridge-websocket-va-livekit.md §4`, `docs/01-product/14-tai-cau-truc-cafe-2d-va-popup-bao-thuc.md §4`.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Gọi `GET /v1/cafe/npcs` và `POST /v1/cafe/npc/ask` với user hợp lệ (`ong-hoa-ngu-van`, `anh-khoa-it`, `thay-kien-toan`, `minh-barista`, ...) | Trả catalog 14 NPC; endpoint `/v1/cafe/npc/ask` dùng đúng `speechRegister` + `EduSkills-VN` gọi Gemini (hoặc mock/live HTTP), trả `{replyTextVi, vietsubLines (<= 2 dòng, <= 46 ký tự), followUpHintVi, expression, gesture, voiceProfile, signatureChime}` | TC-01 (pytest) |
| AC-02 | Gọi `/v1/cafe/npc/ask` không có token, `npcId` không tồn tại, hoặc Gemini trả HTTP 429 / timeout / `GEMINI_KEY_MISSING` | Thiếu/sai token trả `401`; `npcId` lạ trả `404`; lỗi Gemini/mất mạng **trả 200 với fallback đúng văn phong NPC (`isFallback: true`)** chứ không sập 500 | TC-02 (pytest) |
| AC-03 | Di chuyển nhân vật chạm thẳng tường/bàn (`barista-counter-1`, `solo-1`, tường Bắc) hoặc đi sát mép góc bàn (`cornerSlideTolerancePx`) và đi ngang qua NPC | Chặn cứng không xuyên vào rect; khi sượt nhẹ mép góc tự động trượt thoát mượt (`cornerNudgeApplied: true`, không kẹt cứng "cấn góc"); báo chính xác `blockedByIds` khi bị chặn và không xuyên qua solid hitbox NPC | TC-03 (Dart unit) |
| AC-04 | Di chuyển nhanh nhiều bước (delta lớn) hoặc chạm cổng chuyển map (`door-solo-room`, `back-to-cafe`, `door-group-room`, `portal-boss-pvp`) | Sub-stepping chống xuyên tường mỏng; portal chỉ kích hoạt khi đi cùng hướng `travelDirection` (`dot > 0.35`) và tự spawn đúng điểm an toàn ở map đích không vướng collider | TC-04 (Dart unit) |
| AC-05 | Mở tab `Quán Cafe` trên Flutter: di chuyển D-Pad/Joystick, bật chế độ `Hiện vùng chặn (Hitbox)`, đi tới gần NPC và gửi câu hỏi Gemini (kể cả `320dp`) | Thấy nhân vật di chuyển mượt, thấy rõ hitbox tường/bàn/NPC và cảnh báo lúc chạm/trượt góc, hỏi NPC nhận được hộp thoại 2 dòng + biểu cảm + giải thích, fallback gọn khi mất mạng, không tràn ở `320dp` | TC-05 (Flutter widget) |

## Hợp đồng và trường hợp biên

- `GET /v1/cafe/npcs` → `{"npcs": [...14 items...]}`.
- `POST /v1/cafe/npc/ask` → Request: `{"npcId": str, "gradeLevel": str?, "questionText": str (1..600), "recentTurns": [{role, contentVi}] (<=3), "imageBase64": str?}`. Response: `{"npcId", "npcName", "subjectCode", "replyTextVi", "vietsubLines", "followUpHintVi", "expression", "gesture", "voiceProfile", "signatureChime", "modelVersion", "isFallback"}`.
- Mọi ảnh học sinh truyền tạm (nếu có) không lưu xuống DB/disk và không log nội dung. Không gửi API key Gemini về Flutter.

## Quyết định/mâu thuẫn

- `CafeMovementEngine` cài đặt chuẩn `Foot-Hitbox + Axis-Separated Resolution + Corner Nudge` trực tiếp từ số liệu `assets/cafe_v2/maps/*/runtime/map-bundle.json` để vừa cho trải nghiệm chơi/kiểm thử logic va chạm thật ngay trong Flutter ở tab `Quán Cafe`, vừa giữ đúng quy ước tọa độ cho lớp Unity 2D sau này (`V2-04`).
