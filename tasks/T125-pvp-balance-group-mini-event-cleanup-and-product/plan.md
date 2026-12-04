# Plan T125

1. [x] Cập nhật Flutter PvP Engine (`app/lib/domain/game/solo_combat_engine.dart`): thêm `BotDifficulty.caoThu` (`92%`), hỗ trợ phản đòn Chắn `enableBalancedCounter`, giữ nguyên 100% tương thích ngược `solo-three-v0.1`.
2. [x] Nâng cấp Flutter Cafe (`app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`): thêm nhịp `idle-0..3` cho 14 NPC + Hero khi không Reduce Motion, thêm Mini-Event Phòng Nhóm (`cafe-group-mini-event-btn` + `_showGroupMiniEventSheet`) & thanh tiến độ Sóng Đồng Đội.
3. [x] Dọn sạch & Nâng cấp Web (`services/api/app/web/{index.html,portal.css,portal.js}`, `?v=t125`):
   - Xóa cheat `resolveBossAttempt(true)` ở `btn-skill-1/2`/`Digit1/2`, xóa dead code `#btn-hitbox-toggle`/`#btn-clean-cache`/`#web-cache-status`, khóa `[B]` hitbox sau `?debug=1`.
   - Thêm `#boss-difficulty-select` (`0.8x / 1.0x / 1.3x / 1.55x`), hệ thống `Qi (0..3)` + `Giáp (50/50)` + 3 nút chọn thế chiêu (`btn-skill-0`, `btn-skill-1`, `btn-skill-2`).
   - Thêm Mini-Event Phòng Nhóm `#btn-group-event` + `#group-event-dialog` (Sóng Đồng Đội Trà Sữa: câu nhanh + Cheer + thưởng Xu/Buff, không phạt khi thoát).
4. [x] Cập nhật test (`test_t109_web_portal_and_auth_sync.py`, `solo_arena_engine_test.dart`, `t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`), chạy toàn bộ kiểm thử, build Product `flutter build apk --release --dart-define=MINDCLOCK_API_BASE_URL=https://api.ieltsoasis.site`, cập nhật `docs/00-start/01-hien-trang.md`, commit & push `origin/main`.
