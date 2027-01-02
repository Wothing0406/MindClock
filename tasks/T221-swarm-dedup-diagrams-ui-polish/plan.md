# Plan — T221

1. [x] Lưu 3 prompt mẫu vào `.team/prompts/` và hợp nhất bài học vào `.team/memory/`.
2. [x] `QA_EYES` vòng 1 kiểm chứng thật, chụp `before_*.png`, xuất `.team/qa_report.json` (`QA-001`..`QA-006`).
3. [x] `IDEA_UX` chốt `.team/backlog.json` gồm 3 Vertical Slice độc lập.
4. [x] Triển khai song song 3 slice (`36b36c7` `S1-DEDUP-AI`, `0335dbe` `S2-DIAGRAMS-STRICT`, `35470df` `S3-UI-POLISH-SYNC`) và gộp sạch lên `main`.
5. [x] `QA_EYES` vòng 2 kiểm chứng độc lập trên `main`, chụp `after_*.png`, xác nhận hết P0/P1 và ghi `.team/qa_report.json` + `.team/state.json` (`status: "completed"`).
6. [x] Cập nhật `DONE.md`, `.team/memory/lessons-recent.md`, `tasks/T221-.../`, kiểm tra `check_task_records.py`, commit & push lên `origin/main`.
