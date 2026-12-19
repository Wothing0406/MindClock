# Bàn giao — T186

- **Trạng thái cuối:** `done` (backend + Web PWA + tests đạt).
- **Thay đổi chính:**
  - Backend: `services/api/app/services/boss_arena_service.py` (12 Boss + `create_matrix_boss_encounter` + `submit_matrix_checkpoint_result`), `services/api/app/schemas.py`, `services/api/app/routes/v1.py`, `services/api/tests/test_t186_boss_matrix_3_touchpoints.py`.
  - Web PWA: `apps/ios-pwa/src/lib/apiClient.ts`, `apps/ios-pwa/src/components/FocusShiftScreen.tsx` (cửa sổ `mid_check` phút 18–32 + `Đang làm giấy, trả lời sau`).
- **Test / Ngày / Môi trường:**
  - 2026-12-19 (Python 3.13.11 SQLite test DB + mock Gemini): `1 passed, 1 warning in 12.42s`.
  - 2026-12-19 (Node/Vite/Vitest): `vite build` clean (66 modules), `8 passed (8)` files / `27 passed (27)` tests.
- **Rủi ro / lưu ý triển khai:**
  - `mid_check_seen` lưu ở `app.state` theo process (đủ cho single-instance selfhost VPS; nếu scale nhiều worker thì chuyển sang Redis/DB).
- **Điểm tiếp tục chính xác:** Bắt đầu `T187` (`tasks/T187-latex-diagrams-calm-question-ui/`) — mở rộng `diagram_spec_service.py` (`three_phase_circuit`, `ph_scale_bar`, `_verify_diagram_matches_stem`), SVG trong `QuestionDiagramCard.tsx`, và `.mc-question-calm-card` sáng/tối.
