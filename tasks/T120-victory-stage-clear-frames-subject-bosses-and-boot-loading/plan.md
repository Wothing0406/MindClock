# Plan T120

1. [x] Sinh 1 sheet 2×2 chứa 4 khung Victory / Stage-Clear / Defeat / VS-Crest qua `image-generator` và tách nền RGBA sạch (`83KB–214KB`) vào `app/assets/cafe_v2/ui/`.
2. [x] Hoàn thiện Web Game Flow (`services/api/app/web/{index.html,portal.css,portal.js}`):
   - Engine Boot Splash + Real Image Asset Preloader (`#stage-boot-overlay`, `runEngineBootSequence`).
   - Màn Loading Vào Trận VS (`#vs-loading-card`, `showStageLoading`) ghép sprite người chơi vs Boss ngẫu nhiên theo môn.
   - Bảng `SUBJECT_BOSS_POOLS` đủ 10 môn random Boss (`boss-dao-ham`, `boss-ngu-phap`, `boss-phan-ung`) + đồng bộ NPC trọng tài trên `boss-arena`, tăng HP Boss theo `stageLevel` (`1..N`).
   - Khung Chiến thắng / Vượt ải / Thử lại (`#stage-result-overlay`, `showStageResult`) gắn PNG thật, 1–3 Sao, thưởng Xu và nút `Vượt Ải Tiếp Theo`.
3. [x] Đồng bộ Flutter (`cafe_playable_roster.dart`, `solo_arena_view_model.dart`, `arena_screen.dart`):
   - Thêm `CafePlayableRoster.bossForSubject` & `mentorForSubject`, `SoloArenaViewModel.replayNextStage`.
   - Gắn `match-vs-crest.png` vào `_buildLoading` và `victory-banner-frame.png` / `defeat-banner-frame.png` + 1–3 sao + nút `Vượt ải tiếp theo →` vào `_buildSummary`.
4. [x] Cập nhật test (`t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`, `test_t109_web_portal_and_auth_sync.py`), chạy `pytest`, `flutter analyze`, `flutter test` (14 suite), rebuild Docker & verify live `https://api.ieltsoasis.site`.
5. [x] Cập nhật `docs/00-start/01-hien-trang.md`, kiểm tra `check_docs_links.py` & `check_task_records.py`, stage đúng file `T120`, commit & push `origin/main`, ghi SHA vào `handoff.md`.
