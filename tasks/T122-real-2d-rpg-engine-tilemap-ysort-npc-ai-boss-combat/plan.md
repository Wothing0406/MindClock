# Plan T122

1. [x] Tạo hồ sơ `T122` và copy 8 prop PNG RGBA sạch vào `app/assets/cafe_v2/props/` + khai báo `app/pubspec.yaml`.
2. [x] Nâng cấp bố cục Game Viewport trên Web (`index.html`, `portal.css`): mở rộng Canvas toàn chiều ngang, thêm In-Canvas RPG HUD + Fullscreen button (`#btn-fullscreen-game`) + Camera toggle (`#btn-cam-toggle`), thu gọn controls-dock xuống dải dưới gọn gàng.
3. [x] Nâng cấp Engine Game Web (`portal.js`):
   - Vật lý quán tính `vx/vy` + Follow-Cam (`1.22x` + `Cam RPG` toggle) + Hit-Stop `65ms` + Boss White Hit-Flash (`drawWhiteTintedSprite`).
   - `MAP_PROPS` Y-sort occlusion (`monstera-pot`, `round-study-table`, `espresso-machine`, `retro-jukebox`, ...) + hiển thị ly/món vừa order (`state.servedDrinkId`) trên bàn đang ngồi.
   - Grid A\* Pathfinder (`findPathAStar`) + NPC 4-state FSM (`idle / patrol / sit_study / greet`) với perception hysteresis (`105px`/`145px`) & bong bóng emote `!`.
   - Boss AI `hazardZones` (vùng nguy hiểm đỏ đếm ngược né bằng `WASD`/chạm để cộng `+5 ATK`, trúng đòn `-12 HP` + `counter_amber` FX).
4. [x] Nâng cấp Flutter (`app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`): ẩn `cafe-collision-status` & grid/collider debug overlays khỏi release (`if (kDebugMode)`), nâng opacity bản đồ lên 100%, vẽ cổng RPG mềm và thêm `_buildYSortedStageLayers` xếp lớp 8 prop theo độ sâu `fy`.
5. [ ] Cập nhật test (`test_t109_web_portal_and_auth_sync.py`, `t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`), chạy `node --check`, `pytest`, `flutter analyze`, `flutter test`, `check_docs_links.py`, `check_task_records.py`, rebuild Docker & verify live `https://api.ieltsoasis.site` (còn chờ Docker Desktop chạy lại để rebuild container `api` & verify live URL).
