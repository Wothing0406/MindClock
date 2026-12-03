# Đặc tả T118 — Unified Account Sync, Multi-Subject NPC, Clean User Copy & Platform Clarity

## Acceptance Criteria
- **AC-01 (Web `/` no-store & Phân biệt 3 nền tảng rõ ràng):** `GET /` trả `Cache-Control: no-store, max-age=0`; phần Download/Giới thiệu có ma trận rõ tính năng **Web Trình duyệt** vs **Android APK** vs **iOS**.
- **AC-02 (Đồng bộ Cốt truyện & Hỏi mọi môn theo tài khoản):**
  - `POST /v1/cafe/npc/ask` nhận `subjectCode` tùy chọn và trả `subjectCode` + lời giải/gợi ý theo đúng môn + `gradeLevel` đó kể cả khi hỏi NPC khác môn hoặc ở chế độ fallback.
  - Web `portal.js` tách state kinh tế/cốt truyện theo `uid`, tự cập nhật Cốt truyện 4 Chương & môn mặc định theo `gradeLevel`/`selectedSubjects` sau khi đăng nhập, và cho phép chọn cả 10 môn THPT trong đồng hồ & hộp thoại NPC (`#npc-subject-select`).
- **AC-03 (Flutter Clean Copy & Hỏi mọi môn):**
  - `cafe_hub_screen.dart` không còn chữ `Foot-Hitbox` / `Gemini`; `cafe_playable_canvas.dart` chỉ render `cafe-toggle-hitboxes` khi `kDebugMode`.
  - `CafeNpcDialogueDialog` cho phép chuyển môn hỏi đáp nhanh khi học.
