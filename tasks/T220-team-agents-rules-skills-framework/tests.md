# Tests — T220

| AC | Kiểm tra | Kết quả |
|---|---|---|
| AC-1..4 | Đếm và liệt kê file `.team/` (`TEAM_FILE_COUNT= 21`: 5 rules, 4 agents, 6 skills, 3 JSON, 2 memory, 1 `.gitkeep`), parse `state.json`/`qa_report.json`/`backlog.json` bằng `json.loads` (`JSON_OK`), xác nhận `DONE.md` ở root | PASS (2027-01-02, Windows PowerShell 5.1) |
| AC-5 | Rà `AGENTS.md` giữ đủ phần điều phối `.team/` (5 mục) + UI Copywriting + Anti-Hallucination + Deep Thinking + Bất biến sản phẩm & quy trình `tasks/TNNN` | PASS (2027-01-02) |
| AC-6 | `py scripts/check_task_records.py` (`Task records OK`) & `py scripts/check_docs_links.py --file AGENTS.md --file DONE.md` (`PASS local links in 2 Markdown files`) | PASS (2027-01-02) |
