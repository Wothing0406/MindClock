# T125 — Cân bằng Chiêu/Độ khó PvP 1v1, Mini-Event Phòng Nhóm, Dọn sạch Code Cũ Dư thừa & Xuất Product Release

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Dọn sạch 100% tính năng/lối tắt dev/demo còn sót:** Gỡ bỏ hoàn toàn nút/phím tắt gian lận auto-thắng Boss không cần trả lời câu (`Digit1`/`Digit2`/`#btn-skill-1`/`#btn-skill-2` gọi `resolveBossAttempt(true)`), xóa dead DOM listeners (`#btn-hitbox-toggle`, `#btn-clean-cache`, `#web-cache-status`), khóa debug hitbox `[B]` chỉ hoạt động khi `?debug=1` trên Web.
  2. **Cân bằng Chiêu & Độ khó PvP 1v1 (Flutter + Web):**
     - Flutter ([solo_combat_engine.dart](../../app/lib/domain/game/solo_combat_engine.dart)): giữ nguyên baseline `solo-three-v0.1` cho compatibility, bổ sung độ khó thứ 4 **`BotDifficulty.caoThu`** (`92%` chính xác, ưu tiên `Skill 2` → `Skill 1` → `Đánh thường`) + quy tắc **Phản Đòn Chắn (`enableBalancedCounter`)** thưởng `+1 Qi` khi hứng đòn lớn `>= 35` trên `Ward >= 12`.
     - Web ([index.html](../../services/api/app/web/index.html), [portal.js](../../services/api/app/web/portal.js), `?v=t125`): thay cheat button bằng hệ thống **3 Chiêu + Giáp (`50/50`) + Qi (`0..3`)** chọn thế trước khi nộp đáp án (`[0] Đánh thường +1 Qi · 28 ST`, `[1] Chiêu 1 · -1 Qi · 36 ST + 12 Giáp`, `[2] Tuyệt Kỹ · -2 Qi · 52 ST + Hit-Stop 85ms`), kèm bộ chọn **Độ khó 1v1 (`#boss-difficulty-select`)** 4 mức (`Tập sự 0.8x`, `Chuẩn THPT 1.0x`, `Cao Thủ 1.3x`, `Thách Đấu 1.55x`).
  3. **Thêm Mini-Event Trong Phòng Nhóm (`group-study-room` trên Web & Flutter):**
     - Mini-Event đồng đội **"Sóng Đồng Đội Trà Sữa"** trong `group-study-room` (nút `#btn-group-event` / `cafe-group-mini-event-btn`): câu hỏi nhanh theo môn + nút **Cổ vũ nhóm (`Cheer`)** nâng đồng hồ đồng đội `1/3 -> 3/3`, hoàn thành thưởng `+12 Xu` & `+1 Ấm Trà Sữa Nhóm` (`milk-tea-group-pot`); không phạt khi bỏ qua hoặc rời phòng.
  4. **Nâng cấp Animation 14 NPC Flutter & Xuất Product Rõ ràng:**
     - Flutter [cafe_playable_canvas.dart](../../app/lib/ui/features/cafe/views/cafe_playable_canvas.dart): chạy nhịp thở `idle-0..3` sống động cho 14 NPC & nhân vật chính khi `!reduceMotion`, đồng thời biên dịch **Product Android APK (`flutter build apk --release`)** có kiểm chứng dung lượng, SHA256 và báo cáo rõ ràng.
- **Nguồn yêu cầu:** User (`2026-12-04`): `"cân bằng thêm chiêu/độ khó PvP 1v1, hoặc thêm mini-event trong phòng nhóm), nhắn mình phần muốn làm tiếp làm tiếp đi và đã clean hết các tính năng cũ dư thừa chưa? làm lại xong và xuát ra product rõ"`.
- **Chủ sở hữu/reviewer:** AI + QuangDev.
- **Phạm vi file dự kiến:**
  - `tasks/T125-pvp-balance-group-mini-event-cleanup-and-product/*`
  - `app/lib/domain/game/solo_combat_engine.dart`
  - `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`
  - `services/api/app/web/{index.html,portal.css,portal.js}`
  - `services/api/tests/test_t109_web_portal_and_auth_sync.py`
  - `app/test/{solo_arena_engine_test.dart,t105_lobby_roster_cafe_assets_and_combat_fx_test.dart}`
  - `docs/00-start/01-hien-trang.md`
- **Liên quan:** Kế thừa `T061`, `T117`, `T122`, `T124`.
- **Source refs đã đọc:** `services/api/app/game/{combat_catalog.py,combat_engine.py}`, `app/lib/domain/game/{combat_catalog.dart,solo_combat_engine.dart}`, `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`, `services/api/app/web/{index.html,portal.js}`.
- **Điểm tiếp tục:** Đã xong T125 và xuất Android Release APK (`app/build/app/outputs/flutter-apk/app-release.apk`); có thể mở Docker Desktop để `docker compose up -d --build api` đẩy bản Web `?v=t125` ra live `https://api.ieltsoasis.site`, làm iOS trên máy Mac hoặc cân bằng thêm ranked server-authoritative `solo-three-v0.1`.

## Cổng trước coding

- [x] Đã kiểm tra contract tests `solo-three-v0.1` (`combat_catalog_test.dart`, `test_combat_engine.py`) để bảo đảm tương thích ngược.
- [x] Đã rà soát các điểm code cũ/cheat còn sót trong `portal.js` (`btn-skill-1/2`, `btn-hitbox-toggle`, `btn-clean-cache`).
- [x] `spec.md`, `plan.md`, `tests.md` đã có AC/TC cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có kết quả thực tế (gồm log `flutter build apk --release`).
- [x] Docs chuẩn được cập nhật.
- [x] `handoff.md` có SHA commit và điểm tiếp tục.
