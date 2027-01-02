# DONE.md — Sổ nghiệm thu bằng chứng (Evidence Gate)

> Theo [.team/rules/01-evidence-gate.md](.team/rules/01-evidence-gate.md), mọi mục đánh dấu `[DONE]` tại đây **bắt buộc** kèm ít nhất 1 bằng chứng thật sinh ra từ phiên chạy vừa rồi (ảnh `.team/screenshots/*.png`, log/JSON kiểm chứng từ `scripts/verify_*.py`, mã HTTP hoặc kết quả test thực tế).

## Nhật ký gần nhất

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
