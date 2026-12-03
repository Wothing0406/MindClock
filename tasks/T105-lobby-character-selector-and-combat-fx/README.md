# T105 — Lobby Chọn 6 Nhân Vật, Nạp Asset `cafe_v2` Vào App & Hiệu Ứng Bắn Chiêu Nổ

- **Trạng thái:** `verifying`
- **Mục tiêu:** Đưa hệ asset sạch đã cắt trong `assets/cafe_v2/` vào Flutter (`app/assets/cafe_v2/` + `pubspec.yaml`), thêm **bộ chọn 6 nhân vật Lobby** ngay trên `CafeHubScreen` & `CafeGameSettingsPanel`, hiển thị map & sprite thật trên sân Cafe 2D, mở cổng vào `ArenaScreen` từ Cafe, và nâng cấp hiệu ứng **bắn chiêu + nổ trúng đòn + sát thương nổi** trong `ArenaStageWidget`.
- **Nguồn yêu cầu:** Yêu cầu người dùng (04/12/2026): rà soát nhân vật/asset/danh hiệu còn thiếu, mở chọn nhân vật khi vào Lobby, add hình ảnh mới cắt vào asset dự án, và nâng cấp hiệu ứng bắn ra chiêu thức + lập full bộ task kế hoạch cho Đấu Boss & Đấu Rank.
- **Chủ sở hữu/reviewer:** MindClock Team
- **Phạm vi file dự kiến:**
  - `app/pubspec.yaml`, `app/assets/cafe_v2/**`
  - `app/lib/domain/cafe/cafe_playable_roster.dart`
  - `app/lib/ui/features/cafe/views/{cafe_hub_screen.dart,cafe_playable_canvas.dart,cafe_game_settings_panel.dart}`
  - `app/lib/ui/features/arena/views/{arena_stage_widget.dart,arena_screen.dart}`
  - `app/lib/ui/features/guest_shell/views/mindclock_shell_screen.dart`
  - `app/lib/domain/models/guest_workspace.dart`
  - `app/test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`
  - `docs/04-game/07-lo-trinh-chon-tuong-boss-rank-va-hieu-ung-chieu.md`
  - `docs/00-start/01-hien-trang.md`
- **Liên quan:** `T091`, `T096`, `T102`, `T104`, `T106`, `T107`.
- **Source refs đã đọc:** `app/pubspec.yaml`, `app/lib/ui/features/arena/views/arena_stage_widget.dart`, `app/lib/ui/features/arena/views/arena_lobby_panel.dart`, `app/lib/ui/features/cafe/views/cafe_hub_screen.dart`, `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`, `app/lib/ui/features/guest_shell/views/mindclock_shell_screen.dart`.
- **Điểm tiếp tục:** Đã PASS `flutter analyze` (0 issues) và `238/238` `flutter test --no-pub -j 1`; tiến hành commit + push lên `origin/main` và cập nhật SHA xác minh.

## Cổng trước coding

- [x] Đã kiểm tra `t091_arena_spatial_dodge_and_ai_test.dart` (bảo toàn `Color(0x...) == false` & các `ValueKey` `arena-projectile-*`, `arena-hit-impact-*`).
- [x] Đã kiểm tra `AGENTS.md §3` (chỉ đưa asset gốc `assets/cafe_v2/`, không đưa art bên thứ ba chưa duyệt).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` ghi lệnh & kết quả thực.
- [x] Docs chuẩn cập nhật.
- [ ] `handoff.md` ghi SHA push xác minh.
