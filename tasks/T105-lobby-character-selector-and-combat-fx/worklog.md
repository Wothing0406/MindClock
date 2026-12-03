# Nhật ký thực hiện và vòng sửa T105

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-04 | Sync asset & code `CafePlayableRoster`, Lobby 6 nhân vật, nối cổng `ArenaScreen`, nâng cấp `_Projectile` / `_HitSpark` | `assets/cafe_v2/` chưa sync vào `app/assets/cafe_v2/`; `CafeHubScreen` thiếu Lobby chọn 6 tướng và nút mở Đấu trường | Sync `19` chars/boss + `5` maps + `16` items + `6` badges; sửa lỗi `MindClockIcon(..., color)` & `authSession.uid`; đồng bộ test stub `T105` | `flutter analyze --no-pub` (0 issues), targeted tests (23/24; `TC-04` trùng text `-25` ở cả `ArenaSpriteActor` & `_HitSpark`) | Giới hạn matcher `TC-04` vào descendant `arena-hit-impact-bot` |
| 2 / 2026-12-04 | Chạy lại full verification sau khi chỉnh `TC-04` | Cần chứng minh toàn bộ hồi quy (`t091`, `t096`, `t097`, `t102`, `t105` và full suite) đều PASS | Cập nhật `t105_lobby_roster_cafe_assets_and_combat_fx_test.dart` | `flutter test --no-pub -j 1`: **238/238 PASS** (`02:51`), `check_docs_links.py` (892 files), `check_task_records.py` OK | Cập nhật `docs/00-start/01-hien-trang.md` & push `origin/main` |
