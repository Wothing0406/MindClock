# Handoff — T220

- **Trạng thái:** `done`
- **Thay đổi:**
  - Tạo `.team/rules/{01-evidence-gate,02-ui-student-ux,03-ai-verifier-policy,04-media-assets-policy,05-auth-data-stability}.md`
  - Tạo `.team/agents/{00-orchestrator,01-qa-eyes,02-idea-ux,03-builder}.md`
  - Tạo `.team/skills/{skill-qa-visual-audit,skill-ai-dual-pass,skill-media-verifier,skill-npc-arbiter,skill-adaptive-elo,skill-new-feature-slice}.md`
  - Khởi tạo `.team/{state,qa_report,backlog}.json`, `.team/screenshots/.gitkeep`, `.team/memory/{lessons-global,lessons-recent}.md`, root `DONE.md`
  - Hợp nhất `AGENTS.md` (giữ đầy đủ quy chuẩn cũ + thêm trung tâm điều phối `.team/`)
- **Kiểm chứng:** `TEAM_FILE_COUNT= 21`, `JSON_OK`, `Task records OK`, `PASS local links in 2 Markdown files` (2027-01-02, Windows PowerShell 5.1).
- **Rủi ro / Chưa làm:** Chưa chạy vòng `QA_EYES` sống đầu tiên (`.team/qa_report.json` đang `environment_status: "uninitialized"`).
- **Điểm tiếp tục:** Khi người dùng yêu cầu cải tiến/feature/hotfix tiếp theo, đọc `.team/state.json` -> `lessons-global.md` -> `lessons-recent.md` -> 5 rules -> agent/skill tương ứng.
