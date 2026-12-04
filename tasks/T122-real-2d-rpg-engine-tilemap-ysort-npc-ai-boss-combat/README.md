# T122 — Hướng A: Nâng cấp Engine Game 2D Thực thụ (Tilemap Y-Sort, Vật lý Quán tính + Camera, NPC AI FSM/A*, Real-Time Boss Hazards & Fullscreen RPG HUD)

- **Trạng thái:** `verifying`
- **Mục tiêu:** Chuyển hóa sân chơi MindClock trên Web & Flutter từ Prototype 2D tĩnh thành trải nghiệm **Game 2D RPG hoàn chỉnh**: (1) **Fullscreen RPG Viewport + In-Canvas HUD** (gỡ giao diện web form kẹp D-pad khỏi vùng nhìn chính, hỗ trợ Toàn màn hình & đặt ly đồ uống vừa order lên bàn đang ngồi); (2) **Lớp Prop Y-Sort Che Khuất Tự Nhiên** (`monstera-pot`, `round-study-table`, `espresso-machine`, `retro-jukebox`, `oak-bookshelf`, `chalkboard-parabola`, `rolling-whiteboard`, `sunlit-window`) trong `app/assets/cafe_v2/props/`; (3) **Vật lý Quán tính & Follow-Cam** (`vx/vy` gia tốc mượt + camera follow toggle); (4) **NPC AI FSM + Tìm đường Lưới A\*** (`patrol / sit_study / greet` với perception hysteresis & 16-frame animation thật); (5) **Đấu Boss Thời Gian Thực** (Boss di chuyển + vẽ vùng nguy hiểm đỏ có đếm ngược để người chơi né bằng `WASD`/chạm, tích `+5 ATK Phản công`, Hit-Stop 65ms & chớp trắng Boss khi trúng đòn); (6) **Dọn debug status khỏi bản phát hành Flutter (`kDebugMode`) + đồng bộ Prop Y-Sort trên `CafePlayableStageCard`**.
- **Nguồn yêu cầu:** User chốt Hướng A (`ok làm đi`, `2026-12-04`) sau phần đánh giá theo `/godot-2d-movement`, `/unity-tilemap-2d`, `/game-ai`, `/game-art`, `/game-design`.
- **Chủ sở hữu/reviewer:** AI + QuangDev.
- **Phạm vi file dự kiến:**
  - `tasks/T122-real-2d-rpg-engine-tilemap-ysort-npc-ai-boss-combat/*`
  - `app/assets/cafe_v2/props/*.png` (8 props RGBA copy từ `assets/cafe_v2/props/runtime_ortho/`)
  - `app/pubspec.yaml` (`- assets/cafe_v2/props/`)
  - `services/api/app/web/{index.html,portal.css,portal.js}`
  - `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`
  - `app/test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`
  - `services/api/tests/test_t109_web_portal_and_auth_sync.py`
  - `docs/00-start/01-hien-trang.md`
- **Liên quan:** Kế thừa `T113`, `T116`, `T119`, `T120`, `T121`.
- **Source refs đã đọc:** `.agents/skills/{godot-2d-movement,unity-tilemap-2d,game-ai,game-art,game-design}/SKILL.md`, `services/api/app/web/{index.html,portal.css,portal.js}`, `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`.
- **Điểm tiếp tục:** Copy 8 prop PNG vào `app/assets/cafe_v2/props/` và triển khai Engine Game 2D trên Web & Flutter.

## Cổng trước coding

- [x] Đã đọc đủ 5 skill game (`godot-2d-movement`, `unity-tilemap-2d`, `game-ai`, `game-art`, `game-design`) và code Web/Flutter hiện tại.
- [x] Đã xác nhận giữ nguyên toàn bộ ID điều khiển & khả năng truy cập hiện có (D-pad, bàn phím, ARIA, `prefers-reduced-motion`).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [ ] Acceptance trong `spec.md` đạt đủ.
- [ ] Các bước `plan.md` đã đánh dấu thật.
- [ ] `tests.md` có kết quả thực tế.
- [ ] Docs chuẩn được cập nhật.
- [ ] `handoff.md` có SHA commit và điểm tiếp tục.
