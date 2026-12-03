# T118 — Đồng bộ Cốt truyện/NPC/Môn theo Tài khoản, Hỏi mọi Môn trong lúc Học, Sạch Ngôn ngữ Người dùng & Phân biệt Rõ 3 Nền tảng

- **Trạng thái:** `done`
- **Mục tiêu:** Hoàn thiện trải nghiệm đồng bộ & sạch ngôn ngữ người dùng trên Backend, Web và Flutter:
  1. **Web `/` hết stale cache (`no-store, CDN-Cache-Control: no-store`)**: đảm bảo reload thấy ngay bản sạch không còn nút dev cũ.
  2. **Đồng bộ Cốt truyện, Môn học, Trình độ & Túi đồ theo từng tài khoản (`uid`):**
     - `localStorage` của Web phân tách theo `uid` (`eco_<uid>` vs `eco_guest`).
     - Lộ trình 4 Chương tự động cập nhật theo `gradeLevel`, `selectedSubjects`, `goalLabel` của tài khoản đăng nhập; `#study-subject-select`, `#boss-subject-select`, `#room-subject-select` tự đồng bộ theo môn ưu tiên của tài khoản.
  3. **Hỏi NPC tất cả các môn trong lúc học (Backend + Web + Flutter):**
     - `CafeNpcAskRequest` nhận thêm `subjectCode` tùy chọn; `gemini_service.ask_cafe_npc` hướng dẫn theo đúng `subjectCode` + `gradeLevel` đang học (Toán, Văn, Anh, Lý, Hóa, Sinh, Sử, Địa, Tin, GDCD).
     - Web `#vietsub-box` & Flutter `CafeNpcDialogueDialog` có chọn nhanh Môn học để hỏi mọi NPC về mọi môn khi đang ôn.
  4. **Làm sạch UI App Flutter & Phân biệt rõ 3 nền tảng (Web / Android / iOS):**
     - Ẩn `Hitbox: Tắt/Bật` chỉ hiện ở `kDebugMode` (`cafe_playable_canvas.dart`), bỏ chữ `Foot-Hitbox` / `Gemini` trong `cafe_hub_screen.dart`.
     - Làm rõ bảng so sánh tính năng trên Web Trình duyệt vs Android APK vs iOS trên Web Showcase.
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày `04/12/2026` (`/ponytail`).
- **Chủ sở hữu/reviewer:** AI Agent + Người phụ trách MindClock.
- **Phạm vi file dự kiến:** `services/api/app/{web_portal.py,schemas.py,routes/v1.py,services/gemini_service.py}`, `services/api/app/web/{index.html,portal.js}`, `app/lib/ui/features/cafe/views/{cafe_hub_screen.dart,cafe_playable_canvas.dart,cafe_npc_dialogue_sheet.dart}`, tests & `docs/00-start/01-hien-trang.md`.
- **Source refs đã đọc:** `services/api/app/{routes/v1.py,services/gemini_service.py}`, `services/api/app/web/{index.html,portal.js}`, `app/lib/ui/features/cafe/views/{cafe_hub_screen.dart,cafe_playable_canvas.dart,cafe_npc_dialogue_sheet.dart}`, `app/lib/ui/features/study_focus/views/study_space_screen.dart`.
- **Điểm tiếp tục:** Triển khai đồng bộ Backend, Web, Flutter, chạy `pytest` + `flutter analyze` + `flutter test`, rebuild Docker & verify live `https://api.ieltsoasis.site`.

## Cổng trước coding

- [x] Đã rà `CafeNpcAskRequest`, `gemini_service.ask_cafe_npc`, `portal.js`, `cafe_hub_screen.dart`, `cafe_playable_canvas.dart`, `cafe_npc_dialogue_sheet.dart`.
- [x] Đã tạo `spec.md`, `plan.md`, `tests.md` trước khi sửa code.

## Cổng kết thúc

- [x] `pytest` (`11 passed`), `flutter analyze` (`0 issues`), `flutter test` (`19/19`), `check_docs_links.py`, `check_task_records.py` & live `https://api.ieltsoasis.site` PASS.
- [x] Chuẩn bị commit & push `origin/main`, ghi SHA vào `handoff.md`.
