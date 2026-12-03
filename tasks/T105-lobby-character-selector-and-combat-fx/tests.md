# Kế hoạch và kết quả kiểm thử T105

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Kiểm tra danh sách file `app/assets/cafe_v2/` & round-trip `CafeGraphicsSettings` | Đủ ảnh cho `19` nhân vật/boss (`6` playable + `3` boss + `10` NPC), `5` maps, `16` items, `6` badges | `flutter test --no-pub test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart` (Windows) | **PASS** (`04/12/2026`) |
| TC-02 | AC-02 | Mount `CafeHubScreen` & `CafeGameSettingsPanel` ở `320dp`, chọn `anh-khoa-it` & `thay-kien-toan` | Cập nhật `cafeCharacterId`, hiển thị tên + kỹ năng (`Trace O(n)`) trên sân Cafe | `flutter test --no-pub test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart` (Windows) | **PASS** (`04/12/2026`) |
| TC-03 | AC-03 | Mount `MindClockShellScreen` → tab Quán Cafe → bấm `cafe-open-arena-from-cafe` → bấm `arena-close-back` | Mở `ArenaScreen` (`arena-hub-scroll`) và quay lại `cafe-hub-screen` an toàn | `flutter test --no-pub test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart` (Windows) | **PASS** (`04/12/2026`) |
| TC-04 | AC-04 | Render `ArenaStageWidget` với `settleSoloRound` & `reduceMotion: false` | Có `arena-projectile-player-skill_1`, `arena-hit-impact-bot`, floating `-25` trong impact, không lỗi hex literal (`t091 TC-06`) | `flutter test --no-pub -j 1` (Windows) | **PASS** (`238/238`, `04/12/2026`) |
| REG-01 | Chung | Rà toàn bộ codebase Flutter + tài liệu & task records | `0` analyze issues, toàn bộ unit/widget tests & link check PASS | `check_docs_links.py`, `check_task_records.py`, `flutter analyze --no-pub`, `flutter test --no-pub -j 1` | **PASS** (`892` docs OK, `0` issues, `238/238` tests PASS, `04/12/2026`) |
