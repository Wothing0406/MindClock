# Spec — T182

## Acceptance Criteria
- **AC-1 (Zero Drift Across Repo):** Remove generic `'CONG_NGHE'` and `'TECHNOLOGY': 'CONG_NGHE'` from all active code mappings (`SUBJECT_ALIASES`, `SUBJECT_LABELS_VI`, `SUBJECT_PEDAGOGY_RULES_VI`, catalog lists, UI pickers, Flutter, Godot). Only allow safe backward-compat aliasing in input normalizers / DB migration (`'CONG_NGHE'` / `'TECHNOLOGY'` / `'TECHNOLOGY_IND'` -> `'CONG_NGHE_CN'`; `'TECHNOLOGY_AGRI'` -> `'CONG_NGHE_NN'`).
- **AC-2 (Backend, Migration & AI Specialization):**
  - `CONG_NGHE_CN` ("Công nghệ (Công nghiệp)") covers Cơ khí, Động cơ đốt trong, Kỹ thuật điện (mạch 3 pha Y/Δ), Điện tử số.
  - `CONG_NGHE_NN` ("Công nghệ (Nông nghiệp)") covers Đất trồng, Phân bón, Công nghệ giống cây trồng, Lâm nghiệp & Thủy sản / Chăn nuôi bền vững.
  - Distinct prompts, EduSkills pedagogy rules, QD764 exam blueprints, Morning Micro-Quiz bank, and fallback builders so the two branches never mix.
  - Alembic migration updates existing SQL records (`CONG_NGHE` -> `CONG_NGHE_CN`, `technology` -> `technology_ind`) cleanly and idempotently.
- **AC-3 (Full-stack Continuity — Web PWA, BFF, Flutter, Godot):**
  - Web PWA (`catalog.ts`, `TodayDashboardScreen.tsx`, `OnboardingPlanModal.tsx`, `AiPracticeAndTutorScreen.tsx`, `StudyRoomsAndPvpPanel.tsx`, `AlarmEditorModal.tsx`), BFF (`services/ios_web_api`), Android Flutter (`subject_catalog.dart`, `diagnostic_question_bank.dart`, `solo_training_question_bank.dart`), and Godot (`cafe_state.gd`) expose both **Công nghệ (Công nghiệp)** (`CONG_NGHE_CN`) and **Công nghệ (Nông nghiệp)** (`CONG_NGHE_NN`) cleanly without raw codes on UI.
