# Handoff T125

- **Trạng thái:** `done`
- **Ngày hoàn tất:** `2026-12-04`
- **Tóm tắt thay đổi:**
  1. **Dọn sạch lối tắt/code cũ (`services/api/app/web/{index.html,portal.css,portal.js}` `?v=t125`):** Gỡ bỏ cheat `resolveBossAttempt(true)` khỏi `#btn-skill-1`/`#btn-skill-2`/`Digit1`/`Digit2`, xóa dead DOM listeners (`#btn-hitbox-toggle`, `#btn-clean-cache`, `#web-cache-status`), khóa `[B]` hitbox sau `?debug=1`. Ghi nhận phần legacy tách biệt ở `app/lib/domain/game/combat_catalog.dart` (`assets/game/`) và tình trạng Docker Desktop đang tắt trên máy host.
  2. **Cân bằng PvP 1v1 (Flutter + Web):** Thêm `BotDifficulty.caoThu` (`92%`) + `enableBalancedCounter` (`+1 Qi` phản đòn khi hứng `>=35 ST` trên `Ward >=12`) trong `app/lib/domain/game/solo_combat_engine.dart`; trên Web thêm `Giáp 50/50` + `Qi 0..3` + 3 thế chiêu chiến thuật (`#btn-skill-0/1/2`) và 4 mức độ khó (`#boss-difficulty-select`).
  3. **Mini-Event Phòng Nhóm & Animation NPC Flutter:** Bổ sung Mini-Event **"Sóng Đồng Đội Trà Sữa"** (`#btn-group-event` / `#group-event-dialog` trên Web; `cafe-group-mini-event-btn` / `cafe-group-mini-event-sheet` trong `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`, không phạt khi thoát), đồng thời bật animation `idle-0..3` cho 14 NPC + Hero khi `!reduceMotion`.
  4. **Xuất Product Android APK:** Build thành công `app/build/app/outputs/flutter-apk/app-release.apk` (`71,018,886` bytes / `67.7MB`, SHA256 `AC04E8392823B0CE60AAC01D3EF87FAFFC80D2ABC59844A2F8DA068B3408CA20`, API `https://api.ieltsoasis.site`).
- **Kết quả kiểm tra thực tế (`2026-12-04`, Windows):**
  - `node --check services/api/app/web/portal.js` -> PASS.
  - `pytest` (5 file Web/Combat/PvP/Auth/Release gates) -> `21 passed, 1 skipped` (trên offline local không live DB).
  - `flutter analyze --no-pub` (4 file Dart sửa/test) -> `No issues found!`.
  - `flutter test --no-pub` (17 suite Arena/PvP/Cafe/Auth) -> `70 passed, 0 failed`.
  - `flutter build apk --release --no-pub --dart-define=MINDCLOCK_API_BASE_URL=https://api.ieltsoasis.site` -> PASS (`222.0s`).
  - `python scripts/check_docs_links.py` & `python scripts/check_task_records.py` -> PASS.
- **Git & Remote:** Đã commit & push lên nhánh `main` (`6f9065d` / `6f9065ddafb94c0fa5e10eca49abf2d373f2ce99` trên `origin/main`).
- **Rủi ro & Lưu ý:** Docker Desktop đang tắt (`docker info` exit `1`), nên domain live `https://api.ieltsoasis.site` trả HTTP `530` và chưa rebuild container `api` lên `?v=t125`.
- **Điểm tiếp tục chính xác:**
  1. Bật Docker Desktop và chạy `docker compose up -d --build api` để đẩy Web `?v=t125` ra live `https://api.ieltsoasis.site`.
  2. Chuyển bộ 3 tướng Arena (`ha_nhan`, `tuyet_dinh`, `han_boi_phap` ở `app/lib/domain/game/combat_catalog.dart`) sang asset `assets/cafe_v2/` để bỏ hẳn thư mục `assets/game/` khỏi Android APK bundle.
  3. Phát triển iOS trên máy Mac/Xcode theo `docs/05-future/01-ios.md`.
