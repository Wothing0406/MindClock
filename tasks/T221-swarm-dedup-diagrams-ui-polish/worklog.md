# Worklog — T221

- 2027-01-02 (Chặng 1 `QA_EYES`): Phát hiện `QA-001`..`QA-006` trên bản gốc (`HOA_HOC` 20/30, `VAT_LY` 14/30, `CN_CN` 7/30, `CN_NN` 8/30; rò rỉ chéo môn `diagram_spec_service.py` & `variation_table` bỏ `aSign`; modal cập nhật khóa cứng do `vite.config.ts:11` lệch build id `'2026.12.28-t215'`; `GET /v1/cafe/channels` HTTP 500 + iframe tự lồng SPA; nút `<36px` & thẻ nổi đè chữ mobile).
- 2027-01-02 (Chặng 2 `IDEA_UX`): Lưu 3 prompt mẫu vào `.team/prompts/`, cập nhật `.team/memory/`, lập `tasks/T221-.../` và `.team/backlog.json` gồm 3 slice độc lập.
- 2027-01-02 (Chặng 3 `BUILDER` song song): Hoàn tất `S1-DEDUP-AI` (`36b36c7`), `S2-DIAGRAMS-STRICT` (`0335dbe`), `S3-UI-POLISH-SYNC` (`35470df`) và gộp sạch vào `main` (0 conflict).
- 2027-01-02 (Chặng 4 `QA_EYES` v2): Xác nhận toàn bộ P0/P1 đã sửa (`qa_report.json` round 2, `state.json` `status: "completed"`). Ghi nhận 3 P2 nhỏ (`QA-007`..`QA-009`).
