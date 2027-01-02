# DONE.md — Sổ nghiệm thu bằng chứng (Evidence Gate)

> Theo [.team/rules/01-evidence-gate.md](.team/rules/01-evidence-gate.md), mọi mục đánh dấu `[DONE]` tại đây **bắt buộc** kèm ít nhất 1 bằng chứng thật sinh ra từ phiên chạy vừa rồi (ảnh `.team/screenshots/*.png`, log/JSON kiểm chứng từ `scripts/verify_*.py`, mã HTTP hoặc kết quả test thực tế).

## Nhật ký gần nhất

- **2027-01-02 — `[DONE]` `T221` (Swarm `QA -> IDEA -> BUILDER x3 -> QA2`: Chống lặp AI, Sơ đồ chuẩn theo môn & Đánh bóng UI)**
  - Commit đã gộp trên `main`: `36b36c7` (`S1-DEDUP-AI`), `0335dbe` (`S2-DIAGRAMS-STRICT`), `35470df` (`S3-UI-POLISH-SYNC`).
  - Lỗi đã đóng (`QA-001`..`QA-006`): hết lặp đề Boss (`HOA_HOC 30/30`, `TOAN 30/30`, `CONG_NGHE_CN 30/30`, `CONG_NGHE_NN 30/30`, `VAT_LY 29/30`), khóa tách bạch `CONG_NGHE_CN`/`CONG_NGHE_NN` + Dual-Pass verifier 6 tiêu chí, khóa chặt `subjectCode` & parse chính xác cho sơ đồ Web/Flutter (`verify_images.py` `OK=698 BROKEN=0`), bỏ modal cập nhật khóa cứng (`vite.config.ts` `'2026.12.28-t219'`), dọn chữ `LaTeX` khỏi banner server & UI (`banned=[]`), sửa `GET /v1/cafe/channels` HTTP `500` -> `200`, chặn iframe Game Cafe tự lồng ngược SPA (`iframes=0`), đạt `<36px=0` & `overflowX=False`, thêm micro-interactions tuân thủ `prefers-reduced-motion`.
  - Bằng chứng kiểm chứng vòng 2: [qa_report.json](.team/qa_report.json), `scripts/verify_ai_loop.py` (exit 0), `scripts/verify_images.py` (`OK=698 BROKEN=0`), `probe_diagrams.py` (`29/29`), `services/ios_web_api` pytest (`15 passed`), `apps/ios-pwa` `tsc=0` / `vitest 18 files, 55 passed` / `build 4.14s`, Flutter `analyze=0` / `test 12/12`, live CDP Chrome (`register=201`, `login_wrong=401`, `login_ok=200`, `core_cafe_channels=200`, `console_errors=[]`).
  - Ảnh Trước/Sau: `.team/screenshots/before_{desktop,mobile}_{auth,today,cafe,profile}.png` ↔ `.team/screenshots/after_{desktop,mobile}_{auth,today,cafe,profile}.png`.
  - Ghi nhận P2 còn lại / `UNVERIFIED`: `QA-007` (thẻ nổi `Mầm Sáng` còn chạm mép phải nút bước 2 ở scroll `y=0`), `QA-008` (1 assert phân bố ngẫu nhiên `CONG_NGHE_CN` `16/30 > 15` & `VAT_LY` `29/30`), `QA-009` (6 nút phụ đúng `36px`, dưới mức khuyến nghị `44px`); `UNVERIFIED`: Gemini API live, Godot 2D Xvfb, cài APK `adb`.

- **2027-01-02 — `[DONE]` `T220` (Bộ khung điều phối `.team/` & `AGENTS.md`)**
  - Phạm vi: `.team/rules/` (5 file), `.team/agents/` (4 file), `.team/skills/` (6 file), `.team/state.json`, `.team/qa_report.json`, `.team/backlog.json`, `.team/memory/`, `DONE.md`, `AGENTS.md`.
  - Bằng chứng: Ghi nhận tại [tasks/T220-team-agents-rules-skills-framework/tests.md](tasks/T220-team-agents-rules-skills-framework/tests.md) sau khi chạy kiểm tra JSON, `check_task_records.py`, và `check_docs_links.py --file AGENTS.md`.
  - Ghi chú: Chưa chạy vòng `QA_EYES` sống đầu tiên (sẽ cập nhật khi kích hoạt `.team/state.json`).
