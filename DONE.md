# DONE.md — Sổ nghiệm thu bằng chứng (Evidence Gate)

> Theo [.team/rules/01-evidence-gate.md](.team/rules/01-evidence-gate.md), mọi mục đánh dấu `[DONE]` tại đây **bắt buộc** kèm ít nhất 1 bằng chứng thật sinh ra từ phiên chạy vừa rồi (ảnh `.team/screenshots/*.png`, log/JSON kiểm chứng từ `scripts/verify_*.py`, mã HTTP hoặc kết quả test thực tế).

## Nhật ký gần nhất

- **2027-01-03 — `[DONE]` `T224` (Critic Audit & Root-Cause Fix: Tách Game ra Game / App ra App, Godot 2D hitboxes/UI/TF4 inline, `sw.js` guard, WS `4401`, AI anti-bypass & Deploy `0.5.1+8` / `2027.01.03-t224`)**
  - Commit code + bằng chứng đã đẩy `origin/main`: **`d573e04`**. Báo cáo gốc: [.team/qa_critic_report_t224.md](.team/qa_critic_report_t224.md).
  - **Các nhóm lỗi P0/P1 đã sửa dứt điểm:**
    - `sw.js` (`mindclock-ios-shell-v24`): thêm `safeCacheMatch` & `offlineResponse` chặn hoàn toàn `TypeError: Failed to convert value to 'Response'`.
    - `/ws/realtime`: backend `accept()` trước rồi `close(code=4401)` (chặn HTTP `403`); client `apiClient.ts` dừng retry trên `4401`/`1008`/`4001` và giới hạn backoff tối đa 3 lần.
    - AI anti-bypass (`cafe_game_engine_service.py`): khóa nộp trùng `(battle_id, question_id)` (`duplicateBlocked: true`) và giới hạn rapid-guess `<1800ms` (giảm damage tối đa `12`, không cộng combo/bonus).
    - Godot 4.3 (`game_godot/`): chuẩn hóa pixel colliders `cafe-main`, Y-sort, đặt ly nước lên bàn `(545, 356)`, `collision_mask=3`, kẹp bóng thoại `[18..1262]`, ẩn `chat_bar` ngoài `group-study-room`, sửa `_style_paper_btn` disabled/focus (hết chữ trắng mờ `A. 12`), giữ nguyên màu nút học sinh chọn + giải thích TF4 inline ngay dưới từng ý `a/b/c/d`, rút gọn nút cố vấn `"Luyện 3 câu"`, sửa `1x²` → `x²`, xóa sạch `"Elo"` khỏi UI game, làm rõ tên khu `Bàn Tự Học` vs `Đấu 1v1 · Nhóm`.
    - Game ra Game / App ra App + TF4 inline: `CafeGameScreen.tsx` mở thẳng iframe Godot 2D nằm ngang (0 dashboard/dropdown/bảng vàng thừa; sửa không ghi đè `window.MindClockHost.emitToNative`); chuyển `Bảng vàng Quán Học` vào `ProfileScreen.tsx` (`Danh hiệu`) và `MeGuestScreen.dart` (`Huy hiệu`); gỡ dashboard bloat khỏi `CafeHubScreen.dart`; thêm giải thích TF4 inline dưới từng ý ở `AiPracticeAndTutorScreen.tsx` và `diagnostic_practice_sheet.dart`.
  - **Kiểm chứng thật:**
    - `services/ios_web_api/tests/test_t224_ws_and_antibypass.py` + `test_t223_game_ai_leaderboards.py`: **3 passed** (`4.39s`).
    - `services/api/tests/test_t172_curriculum_17k_grading_and_gmail.py` + `test_t191_force_update_backup_and_daily_pick.py` (SQLite override): **7 passed** (`12.04s`).
    - Godot 4.3 headless (`res://tests/test_runner.tscn`): **`GODOT_HEADLESS_TEST_PASS coins=51 practiced=9 room=MC-8899 zone=cafe-main hero=gia-huy`**; export WebGL2 + `.gz` và đồng bộ Android assets OK.
    - `apps/ios-pwa`: `tsc --noEmit` exit `0`, `vitest run` **20/20 files (67/67 tests)**, `npm run build` exit `0`.
    - Android Flutter: `flutter analyze` **`No issues found!`**, widget tests **7/7 passed**, Release APK `0.5.1+8` (`95,894,314` bytes).
    - Chrome CDP (`1280x800` & `390x844`): [.team/t224_cdp_audit.json](.team/t224_cdp_audit.json) + 5 ảnh [.team/screenshots/after_t224_desktop_today.png](.team/screenshots/after_t224_desktop_today.png), `after_t224_mobile_today.png`, `after_t224_desktop_profile_leaderboard.png`, `after_t224_desktop_game_2d.png`, `after_t224_mobile_game_2d.png` — **`consoleErrors: []`, `swErrors: []`, `ws403: []`, `http405: []`, `failedRequests: []`, `overflowX: false`, `bannedHit: null`, `hasLeaderboard: true`, `hasIframe: true`, `iframeHasCanvas: true`, `selects: 0`, `hasDashboardBloat: false`**.
  - **Live Deploy VPS `dell`:**
    - `selfhost-api-1`, `selfhost-ios-web-api-1`, `selfhost-ios-pwa-1`: tất cả **`healthy`**.
    - External `GET https://mindclock.online/api/v1/app-version`: **`HTTP 200`** (`webBuildId: "2027.01.03-t224"`, `forceWebUpdate: false`, `androidVersionName: "0.5.1"`, `androidVersionCode: 8`).
    - External `HEAD https://mindclock.online/download/mindclock-android.apk`: **`HTTP 200`** (`Content-Length: 95894314`).
    - Origin `GET http://127.0.0.1:18088/godot-cafe/index.html`: **`HTTP 200`** (`<title>MindClock Game Cafe</title>`, `MindClockHost` = `1`).
    - Origin `GET http://127.0.0.1:18088/sw.js`: **`HTTP 200`**, `Cache-Control: no-store, no-cache, must-revalidate, max-age=0`, `mindclock-ios-shell-v24`.
    - Origin `ws://127.0.0.1:8010/ws/realtime` & `ws://ios-pwa:8080/ws/realtime`: **`WS_CLOSE 4401 AUTH_REQUIRED`** (không còn HTTP `403`).
    - Lưu ý Cloudflare: request CLI không phải trình duyệt tới HTML/JS/WS từ bên ngoài gặp Cloudflare managed challenge (`Just a moment...` / `403`); đã xác minh trực tiếp trên origin container.

- **2027-01-02 — `[DONE]` `T223` (Game Cafe Overhaul, Boss AI FSM, Storyline, Quests, Leaderboards 5 Tab & P0 Update Loop Fix — `0.5.0+7` / commit `4b19a4d`)**
  - Commit đã đẩy `origin/main` và deploy live: **`4b19a4d`** (hotfix nginx `no-store` + `error_page 405 =200 /index.html` + `updateChecker.ts` `8e0ebeb`).
  - Bằng chứng: `.team/t223_cdp_audit.json` (`8/8` views sạch), `services/ios_web_api` `19/19`, `services/api` `test_t223_boss_ai_fsm` `3/3` + `18` test CI Job 2 đã sửa, Kotlin `:app:testDebugUnitTest` BUILD SUCCESSFUL, APK `0.5.0+7` (`93,060,646` B, nay đã được nâng cấp bởi `T224` `0.5.1+8`).

- **2027-01-02 — `[DONE]` `T222` (Cải tổ toàn diện đồ án MindClock: AI Neuro-Symbolic, Adaptive Model 2 tầng, 4-NPC Arbiter, Popup/Notification/Widget & Deploy `0.4.0+6` / `2027.01.02-t222`)**
  - Commit code đã đẩy `origin/main`: `057d5ab` (`S1-AI-NEUROSYMBOLIC-ELO`), `ec0da38` (`S2-NPC-ARBITER-NOTIF-API`), `bb0cf64` (`S3-WEB-DESIGN-SYSTEM-POPUPS-WIDGETS`), `4052fe1` (`S4-ANDROID-WIDGET-POPUPS-SYNC`), merge `e3c58ac`, polish + release bump + CDP `d180af4`.
  - **AI & Neuro-Symbolic (`eval_ai_quality.py`, `verify_ai_loop.py`, `verify_images.py`, `export_dataset.py`):**
    - [eval_ai_quality_metrics.json](docs/03-quality/eval_ai_quality_metrics.json): 12 môn (`72` câu), `verifierPassRate=1.0`, `verifierMetaCoverage=1.0`, `branchLeaks=0`, `sympyAdversarialAccuracy=1.0 (6/6)`, `scienceRejectionAccuracy=1.0 (6/6)`, `diagramAccuracy=1.0 (8/8)`, `CONG_NGHE_CN maxTopic=11/30` (eval) / `14/30` (loop), `VAT_LY 30/30` unique (`0` exhausted warnings), `bannedJargonCount=0`, `eveningCoffeeViolations=0`, `part2CliffBoostVerified=true`.
    - `verify_images.py`: `OK=698 BROKEN=0 MISSING_WHEN_REQUIRED=0 VIOLATIONS=0`.
    - `export_dataset.py --include-bank`: `train_sft.jsonl` (`72` dòng, `99,628` B), `train_critic.jsonl` (`4` dòng, `3,536` B).
  - **Test suites & Build:**
    - `services/ios_web_api/tests`: **18 passed**, 1 warning.
    - `services/api/tests/test_t221_ai_dedup_verifier.py` + `test_t222_adaptive_neurosymbolic.py`: **12 passed**, 1 warning.
    - `apps/ios-pwa`: `tsc --noEmit` exit 0, `vitest run` **19/19 file (62/62 tests passed)** (sau bản vá `createPortal`, `t222UiStandardization.test.tsx` **7/7 passed**), `npm run build` OK (`2.56s`).
    - Android Flutter: `flutter analyze` **`No issues found!`**, `t222`+`t177` **8/8 passed**, Release APK `0.4.0+6` built (`93,027,878` B, SHA-256 `642A7D47A3474114E50747C02CD2EE50177F5B15F9446F5E45AC55B687C626D3`).
  - **Live Chrome CDP (`1280x800` & `390x844`):** [.team/t222_cdp_audit.json](.team/t222_cdp_audit.json) + 10 ảnh `.team/screenshots/after_t222_{desktop,mobile}_{auth,today,notifications,share916,profile}.png` — `register=201`, `login_wrong=401`, `login_ok=200`, `me=200`, `notifications=200 (5)`, `adaptive_profile=200`, `npc_arbiter_turn=200 (khoi)`, `app_version=200 (2027.01.02-t222)`, `consoleErrors=[]`, `failedRequests=[]`, **10/10 views `overflowX=false`, `buttonsUnder44px=[]` (`QA-009` closed), `miniPetOverlaps=[]` (`QA-007` closed), `bannedJargonHits=[]`**.
  - **Live Deploy VPS `dell`:**
    - Containers: `selfhost-ios-pwa-1`, `selfhost-ios-web-api-1`, `selfhost-api-1`, `selfhost-postgres-1`, `selfhost-redis-1` đều **`healthy`**.
    - `https://mindclock.online/api/v1/app-version`: **`HTTP 200`** (`webBuildId: "2027.01.02-t222"`, `androidVersionName: "0.4.0"`, `androidVersionCode: 6`).
    - `https://mindclock.online/download/mindclock-android.apk`: **`HTTP/2 200`** (`content-length: 93027878`).
    - Lưu ý: `curl` bare User-Agent tới `/` và `/health` qua Cloudflare trả `403` (bot check); đã xác nhận container `healthy`.
  - **Báo cáo tổng kết đồ án:** [docs/03-quality/05-bao-cao-danh-gia-he-thong-ai-va-do-an.md](docs/03-quality/05-bao-cao-danh-gia-he-thong-ai-va-do-an.md).
  - **`UNVERIFIED`:** Gọi Gemini API trả phí trực tiếp (giữ quota bằng `GEMINI_MOCK_MODE=true`), cài đặt APK & ghim Widget vật lý qua `adb` trên điện thoại Android thật, Godot 2D Xvfb/WebGL2.

- **2027-01-02 — `[DONE]` `T221` (Swarm `QA -> IDEA -> BUILDER x3 -> QA2`: Chống lặp AI, Sơ đồ chuẩn theo môn & Đánh bóng UI)**
  - Commit đã gộp trên `main`: `36b36c7` (`S1-DEDUP-AI`), `0335dbe` (`S2-DIAGRAMS-STRICT`), `35470df` (`S3-UI-POLISH-SYNC`).
  - Lỗi đã đóng (`QA-001`..`QA-006`): hết lặp đề Boss (`HOA_HOC 30/30`, `TOAN 30/30`, `CONG_NGHE_CN 30/30`, `CONG_NGHE_NN 30/30`, `VAT_LY 29/30`), khóa tách bạch `CONG_NGHE_CN`/`CONG_NGHE_NN` + Dual-Pass verifier 6 tiêu chí, khóa chặt `subjectCode` & parse chính xác cho sơ đồ Web/Flutter (`verify_images.py` `OK=698 BROKEN=0`), bỏ modal cập nhật khóa cứng (`vite.config.ts` `'2026.12.28-t219'`), dọn chữ `LaTeX` khỏi banner server & UI (`banned=[]`), sửa `GET /v1/cafe/channels` HTTP `500` -> `200`, chặn iframe Game Cafe tự lồng ngược SPA (`iframes=0`), đạt `<36px=0` & `overflowX=False`, thêm micro-interactions tuân thủ `prefers-reduced-motion`.
  - Bằng chứng kiểm chứng vòng 2: [qa_report.json](.team/qa_report.json), `scripts/verify_ai_loop.py` (exit 0), `scripts/verify_images.py` (`OK=698 BROKEN=0`), `probe_diagrams.py` (`29/29`), `services/ios_web_api` pytest (`15 passed`), `apps/ios-pwa` `tsc=0` / `vitest 18 files, 55 passed` / `build 4.14s`, Flutter `analyze=0` / `test 12/12`, live CDP Chrome (`register=201`, `login_wrong=401`, `login_ok=200`, `core_cafe_channels=200`, `console_errors=[]`).
  - Ảnh Trước/Sau: `.team/screenshots/before_{desktop,mobile}_{auth,today,cafe,profile}.png` ↔ `.team/screenshots/after_{desktop,mobile}_{auth,today,cafe,profile}.png`.
  - Ghi nhận P2 còn lại (đã đóng hết trong `T222`): `QA-007`, `QA-008`, `QA-009`.

- **2027-01-02 — `[DONE]` `T220` (Bộ khung điều phối `.team/` & `AGENTS.md`)**
  - Phạm vi: `.team/rules/` (5 file), `.team/agents/` (4 file), `.team/skills/` (6 file), `.team/state.json`, `.team/qa_report.json`, `.team/backlog.json`, `.team/memory/`, `DONE.md`, `AGENTS.md`.
  - Bằng chứng: Ghi nhận tại [tasks/T220-team-agents-rules-skills-framework/tests.md](tasks/T220-team-agents-rules-skills-framework/tests.md) sau khi chạy kiểm tra JSON, `check_task_records.py`, và `check_docs_links.py --file AGENTS.md`.
