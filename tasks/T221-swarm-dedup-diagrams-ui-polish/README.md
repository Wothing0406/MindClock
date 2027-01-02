# T221 — Swarm cải tiến chống lặp AI, sơ đồ chuẩn theo môn & đánh bóng UI đồng bộ

- **Trạng thái:** `done`
- **Mục tiêu:** Chạy trọn vòng điều phối đa tác nhân (`QA_EYES` -> `IDEA_UX` -> 3 Vertical Slices `BUILDER` -> `QA_EYES` v2) để xử lý triệt để lặp câu hỏi (đặc biệt Boss Hóa/Lý/Toán) + tách `CONG_NGHE_CN`/`CONG_NGHE_NN`, chuẩn hóa sơ đồ/hình minh họa theo đúng môn (`needs_image` nghiêm ngặt), và nâng cấp hiệu ứng phản hồi + copy tiếng Việt tự nhiên đồng bộ Web/API.
- **Nguồn yêu cầu:** Điều phối swarm MindClock ngày 2027-01-02 (`.team/state.json` `mode: IMPROVE`).
- **Chủ sở hữu/reviewer:** `idea-ux` (spec/backlog) · `ai-dedup-builder`, `diagram-builder`, `ui-polish-builder` (triển khai) · `qa-eyes` (kiểm chứng vòng 1 & 2).
- **Phạm vi file:** `.team/prompts/*`, `.team/memory/*`, `.team/backlog.json`, `.team/qa_report.json`, `.team/state.json`, `.team/screenshots/*`, `DONE.md`, `tasks/T221-swarm-dedup-diagrams-ui-polish/*`, cùng 3 commit `36b36c7`, `0335dbe`, `35470df`.
- **Liên quan:** Kế thừa bộ khung `.team/` từ `T220` và bản sửa `T217`–`T219`.
- **Source refs đã đọc:** `AGENTS.md`, `.team/state.json`, `.team/memory/lessons-global.md`, `.team/memory/lessons-recent.md`, `.team/rules/01..05`, `.team/agents/00..03`, `.team/skills/skill-*.md`, `scripts/check_task_records.py`.
- **Điểm tiếp tục:** Xử lý 3 P2 tùy chọn (`QA-007` vị trí thẻ nổi `Mầm Sáng` ở scroll `y=0`, `QA-008` cân bằng phân bố `CONG_NGHE_CN`/`VAT_LY` `30/30`, `QA-009` nâng 6 nút phụ `36px` -> `44px`) và deploy VPS khi người dùng xác nhận.

## Cổng trước coding

- [x] Đã đọc tài liệu quy chuẩn `.team/` và bài học `T217`–`T220`.
- [x] Đã lưu 3 prompt mẫu vào `.team/prompts/`, hợp nhất 7 quy tắc xương máu vào `lessons-global.md` và thêm mẫu vào `lessons-recent.md`.
- [x] Nhận `.team/qa_report.json` (vòng 1) từ `qa-eyes` và chốt chi tiết `spec.md`, `plan.md`, `tests.md` + `.team/backlog.json`.

## Cổng kết thúc

- [x] Acceptance P0/P1 của 3 slice `S1-DEDUP-AI`, `S2-DIAGRAMS-STRICT`, `S3-UI-POLISH-SYNC` đạt; ghi rõ 3 P2 nhỏ & `UNVERIFIED`.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường thực tế.
- [x] `DONE.md` và `.team/memory/lessons-recent.md` đã cập nhật bằng chứng.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục chính xác.
