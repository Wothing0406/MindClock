# Bàn giao — T187

- **Trạng thái cuối:** `done` (backend + Web PWA + tests đạt).
- **Thay đổi chính:**
  - Backend: `services/api/app/services/diagram_spec_service.py` (`three_phase_circuit`, `ph_scale_bar`, `_verify_diagram_matches_stem`, check tab `\t` trong `validate_latex_delimiters`), `services/api/tests/test_t187_diagrams_latex.py`.
  - Web PWA: `apps/ios-pwa/src/components/QuestionDiagramCard.tsx`, `apps/ios-pwa/src/styles.css` (`.mc-question-calm-card`), `apps/ios-pwa/src/components/AiPracticeAndTutorScreen.tsx`, `apps/ios-pwa/src/components/FocusShiftScreen.tsx`, `apps/ios-pwa/src/__tests__/t187CalmDiagrams.test.tsx`.
- **Test / Ngày / Môi trường:**
  - 2026-12-19 (Python 3.13.11): `1 passed in 0.14s`.
  - 2026-12-19 (Node/Vite/Vitest): `vite build` clean (66 modules), `9 passed (9)` files / `30 passed (30)` tests.
- **Điểm tiếp tục chính xác:** Bắt đầu task cuối **`T188`** (`tasks/T188-pixel-lobby-group-chat-receipt-qa/`) — khóa chat tự do trong ca tập trung (`403 CHAT_LOCKED_DURING_FOCUS`), 3 tín hiệu 1 chạm pixel (`focusing|cheer|break5`), lọc Lobby, Biên lai ca học và tổng kiểm Regression toàn stack.
