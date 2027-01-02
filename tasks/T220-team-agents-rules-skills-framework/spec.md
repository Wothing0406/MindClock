# Spec — T220

## Acceptance Criteria
- **AC-1 (5 file luật cốt lõi):** Tồn tại đủ `.team/rules/01-evidence-gate.md`, `02-ui-student-ux.md`, `03-ai-verifier-policy.md`, `04-media-assets-policy.md`, `05-auth-data-stability.md`.
- **AC-2 (4 file vai trò agent):** Tồn tại đủ `.team/agents/00-orchestrator.md`, `01-qa-eyes.md`, `02-idea-ux.md`, `03-builder.md`.
- **AC-3 (6 file kỹ năng tách riêng):** Tồn tại đủ `.team/skills/skill-qa-visual-audit.md`, `skill-ai-dual-pass.md`, `skill-media-verifier.md`, `skill-npc-arbiter.md`, `skill-adaptive-elo.md`, `skill-new-feature-slice.md` (không nhân đôi bản trùng).
- **AC-4 (State, Memory & Sổ bằng chứng):** Tồn tại `.team/state.json`, `.team/qa_report.json`, `.team/backlog.json` (JSON hợp lệ), `.team/memory/lessons-global.md`, `.team/memory/lessons-recent.md`, `.team/screenshots/.gitkeep`, và `DONE.md` ở root repo.
- **AC-5 (Hợp nhất `AGENTS.md`):** `AGENTS.md` mở đầu bằng trung tâm điều phối `.team/` (5 mục chuẩn) và giữ nguyên toàn bộ quy tắc UI Copywriting (`<= 4` từ/nút), Anti-Hallucination, Deep Thinking Before Coding, Nguồn thẩm quyền, Bất biến sản phẩm/dữ liệu và quy trình `tasks/TNNN`.
- **AC-6 (Kiểm chứng cấu trúc & link):** `py scripts/check_task_records.py` in `Task records OK`, `py scripts/check_docs_links.py --file AGENTS.md` in `PASS`, JSON parse sạch, không stage `.forge/`.
