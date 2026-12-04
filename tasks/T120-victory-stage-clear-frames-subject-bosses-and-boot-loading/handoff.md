# Handoff T120

- **Trạng thái:** `done`
- **Tóm tắt thay đổi:**
  - Sinh và tách nền RGBA 4 khung đồ họa mới dưới `app/assets/cafe_v2/ui/`: `victory-banner-frame.png`, `stage-clear-frame.png`, `defeat-banner-frame.png`, `match-vs-crest.png`.
  - Web Game (`services/api/app/web/{index.html,portal.css,portal.js}`): bổ sung màn Khởi động Engine & Nạp Tài nguyên (`#stage-boot-overlay`), Loading Vào Trận VS (`#vs-loading-card`), bảng `SUBJECT_BOSS_POOLS` random Boss & Trọng tài NPC theo đúng 10 môn THPT, leo Ải `1..N`, và Khung Chiến Thắng / Vượt Ải / Thử Lại (`#stage-result-overlay`) có 1–3 sao, thưởng Xu và nút Vượt ải tiếp theo.
  - Flutter (`cafe_playable_roster.dart`, `solo_arena_view_model.dart`, `arena_screen.dart`): đồng bộ `bossForSubject`, `mentorForSubject`, `replayNextStage`, huy hiệu VS ở màn loading và khung Victory/Defeat + nút `Vượt ải tiếp theo →` ở màn tổng kết.
- **Cách kiểm tra:**
  - `node --check services/api/app/web/portal.js` & `services/api/.venv/Scripts/python.exe -m pytest -q services/api/tests/test_t109_web_portal_and_auth_sync.py services/api/tests/test_t115_real_email_and_google_auth.py services/api/tests/test_t085_profile_showcase_and_weekly_leaderboard.py services/api/tests/test_t088_release_gates.py services/api/tests/test_cafe_npc_gemini.py` (`13 passed`)
  - `flutter analyze --no-pub` (`0 issues`) & `flutter test --no-pub` trên 14 suite Arena/Cafe (`45/45 PASS`)
  - Live `https://api.ieltsoasis.site` (`LIVE_T120_OK`)
- **Commit & Nhánh:** `d8dfda1` (`d8dfda1d1458c312a77d7f4d9a454918407daa0e`) trên nhánh `main` (`origin/main`).
- **Điểm tiếp tục chính xác:** Toàn bộ luồng Khởi động, Loading VS, Random Boss theo môn-NPC và Khung Chiến thắng/Vượt ải đã live trên Web & đồng bộ Flutter; các mở rộng về sau (như thay 8 sprite nhân vật phụ chưa dùng ở Sảnh chính) có thể thực hiện trong task riêng.
