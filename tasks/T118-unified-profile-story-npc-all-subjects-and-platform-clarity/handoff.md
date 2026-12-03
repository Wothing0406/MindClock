# Bàn giao T118

- **Trạng thái cuối:** `done`
- **Commit & Remote đã xác minh:** nhánh `main`, commit `0f97cf3718fe74f5c17b1ab6b9d6a7daef616474` (`origin/main` khớp `0f97cf3`).
- **Thay đổi chính:**
  - `services/api/app/{web_portal.py,schemas.py,routes/v1.py,services/gemini_service.py}`: bật `no-store` cho `/` chống stale cache Cloudflare/browser; mở rộng `CafeNpcAskRequest` & `ask_cafe_npc` hỗ trợ `subjectCode` cho cả 10 môn THPT theo `gradeLevel`.
  - `services/api/app/web/{index.html,portal.js}`: tách tiến độ kinh tế/cốt truyện theo UID, sinh 4 chương theo `gradeLevel`/`selectedSubjects`/`goalLabel`, đồng bộ tự động môn vào timer/NPC/Boss/Phòng học, thêm `#npc-subject-select` hỏi mọi môn trong thoại NPC & làm rõ ma trận **Web / Android / iOS**.
  - `app/lib/.../{cafe_hub_screen.dart,cafe_playable_canvas.dart,cafe_npc_gateway.dart,remote_cafe_npc_gateway.dart,debug_fixture_cafe_npc_gateway.dart,cafe_npc_dialogue_sheet.dart}`: ẩn `Hitbox` ở release (`if (kDebugMode)`), dọn từ ngữ kỹ thuật, thêm chọn môn hỏi mọi NPC (`CafeSubjectAskGateway` + chips `cafe-npc-subject-*`).
- **Kiểm chứng (`04/12/2026`):** `pytest -q` (`11 passed, 1 warning in 21.74s`), `flutter analyze --no-pub` (`0 issues`), `flutter test` (`19/19 PASS`), live `https://api.ieltsoasis.site` (`no-store`, `googleEnabled=True`, `mailinator->422`, AI/DB cleanup `202`) PASS.
- **Điểm tiếp tục:** Kiểm tra `check_docs_links.py` & `check_task_records.py`, commit & push `origin/main`, ghi SHA vào đây.
