# Handoff T121

- **Trạng thái:** `done`
- **Tóm tắt thay đổi:**
  - Hoàn thiện đủ **16 frame pixel-art thật** cho cả 8 nhân vật còn thiếu (`ms-vy-anh`, `chi-trang-hoa`, `anh-nam-sinh`, `bac-minh-su`, `co-ha-dia`, `coach-an-dgnl`, `khoi-chuyen-sinh`, `bao-thach-thuc`) → `19/19` thư mục nhân vật dưới `app/assets/cafe_v2/characters/` đều có `>= 16` PNG RGBA (`min 4,729B`).
  - Bổ sung bộ **24 Hiệu ứng nhân vật & chiến đấu FX (`app/assets/cafe_v2/fx/`)**: `slash_teal`, `counter_amber`, `heal_emerald`, `victory_burst`, `focus_halo`, `walk_dust`.
  - Tích hợp chạy animation + FX thật trên Web Canvas (`portal.js`) & Flutter (`pubspec.yaml`, `cafe_playable_roster.dart`, `mentorForSubject`).
- **Cách kiểm tra:**
  - `node --check services/api/app/web/portal.js` & `pytest` (`13 passed`)
  - `flutter analyze --no-pub` (`0 issues`) & `flutter test --no-pub` trên 14 suite (`45/45 PASS`)
  - Live `https://api.ieltsoasis.site` (`LIVE_T121_OK (66 URLs verified)`)
- **Commit & Nhánh:** `16b0464` (`16b04646c6a33abd636e7ea906a0ff531687ca81`) trên nhánh `main` (`origin/main`).
- **Điểm tiếp tục chính xác:** Toàn bộ kho asset nhân vật (19/19 × 16+ frame) và hiệu ứng FX nhân vật (6 chuỗi × 4 frame) đã hoàn chỉnh trên repo & Web live. Nếu quyết định nâng cấp sâu thành Game 2D theo Hướng A (Fullscreen HUD, Tilemap 3 lớp tách Props Y-sort, FSM NPC + Boss AI né đòn thời gian thực), tạo task `T122`.
