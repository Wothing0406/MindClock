# Kế hoạch thực hiện T118

| Bước | Việc làm và file dự kiến | Trạng thái |
| --- | --- | --- |
| 1 | Tạo task T118 và rà soát Backend + Web + Flutter | [x] |
| 2 | Cập nhật `web_portal.py`, `schemas.py`, `routes/v1.py`, `gemini_service.py` (no-store `/`, `subjectCode` trên NPC ask) | [x] |
| 3 | Cập nhật Web `index.html`, `portal.js` (cốt truyện & kinh tế theo UID + trình độ/môn, chọn 10 môn trong timer & NPC, ma trận 3 nền tảng) & Flutter (`cafe_hub_screen.dart`, `cafe_playable_canvas.dart`, `cafe_npc_dialogue_sheet.dart`) | [x] |
| 4 | Bổ sung test Backend & Flutter, chạy full `pytest` + `flutter analyze` + `flutter test`, rebuild Docker & verify live `https://api.ieltsoasis.site` + git push | [x] |
