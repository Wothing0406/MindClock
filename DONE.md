# DONE.md — Sổ nghiệm thu bằng chứng (Evidence Gate)

> Theo [.team/rules/01-evidence-gate.md](.team/rules/01-evidence-gate.md), mọi mục đánh dấu `[DONE]` tại đây **bắt buộc** kèm ít nhất 1 bằng chứng thật sinh ra từ phiên chạy vừa rồi (ảnh `.team/screenshots/*.png`, log/JSON kiểm chứng từ `scripts/verify_*.py`, mã HTTP hoặc kết quả test thực tế).

## Nhật ký gần nhất

- **2027-01-02 — `[DONE]` `T220` (Bộ khung điều phối `.team/` & `AGENTS.md`)**
  - Phạm vi: `.team/rules/` (5 file), `.team/agents/` (4 file), `.team/skills/` (6 file), `.team/state.json`, `.team/qa_report.json`, `.team/backlog.json`, `.team/memory/`, `DONE.md`, `AGENTS.md`.
  - Bằng chứng: Ghi nhận tại [tasks/T220-team-agents-rules-skills-framework/tests.md](tasks/T220-team-agents-rules-skills-framework/tests.md) sau khi chạy kiểm tra JSON, `check_task_records.py`, và `check_docs_links.py --file AGENTS.md`.
  - Ghi chú: Chưa chạy vòng `QA_EYES` sống đầu tiên (sẽ cập nhật khi kích hoạt `.team/state.json`).
