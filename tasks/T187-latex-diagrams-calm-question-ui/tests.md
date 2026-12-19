# Tests & Bug-Check Plan — T187

| TC | Maps to | Kịch bản kiểm thử & Rủi ro bug | Status |
|---|---|---|---|
| TC-1 | AC-1 | `validate_latex_delimiters` phát hiện dấu `$` lẻ, ngoặc `{}` lỗi và tab `\t` hỏng lệnh LaTeX | PASS (`test_t187_diagrams_latex.py`) |
| TC-2 | AC-2 | Câu `CONG_NGHE_CN` nối sao Y → sinh & render SVG `three_phase_circuit` đúng nhãn `U_d`, `U_p` | PASS (`test_t187_diagrams_latex.py` + `t187CalmDiagrams.test.tsx`) |
| TC-3 | AC-2 | Câu `CONG_NGHE_NN` có `pH = 4,2` → sinh & render SVG `ph_scale_bar` vùng `Chua` | PASS (`test_t187_diagrams_latex.py` + `t187CalmDiagrams.test.tsx`) |
| TC-4 | AC-2 | Câu chữ thuần không nhắc hình/mạch/pH → `null` (chống bug dư hình) | PASS (`test_t187_diagrams_latex.py` + `t187CalmDiagrams.test.tsx`) |
| TC-5 | AC-3 | `.mc-question-calm-card` hỗ trợ light/dark (`#fbfbf8`/`#162238`), nút `>= 48px`, áp dụng trong `AiPracticeAndTutorScreen` & `FocusShiftScreen` | PASS (build + Vitest `9/9 files / 30 tests`) |

## Kết quả chạy thực tế (2026-12-19)
- Backend pytest: `Push-Location services/api; .\.venv\Scripts\pytest.exe tests/test_t187_diagrams_latex.py -v` → **`1 passed in 0.14s`**.
- Web PWA: `npm --prefix apps/ios-pwa run build && npm --prefix apps/ios-pwa test -- --run` → **`vite build` clean (66 modules), `9 passed (9)` files / `30 passed (30)` tests**.
