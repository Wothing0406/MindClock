# Kế hoạch triển khai — T187

1. [x] Mở rộng `diagram_spec_service.py`: thêm `three_phase_circuit` (`CONG_NGHE_CN`), `ph_scale_bar` (`CONG_NGHE_NN`), `_verify_diagram_matches_stem`, và phát hiện ký tự tab `\t` lỗi lệnh LaTeX trong `validate_latex_delimiters`.
2. [x] Bổ sung renderer SVG tương ứng và bộ trích xuất dự phòng trong `apps/ios-pwa/src/components/QuestionDiagramCard.tsx`.
3. [x] Thiết kế `.mc-question-calm-card` sáng/tối (`#fbfbf8` / `#162238`, nút `>= 48px`, `line-height: 1.65`) trong `apps/ios-pwa/src/styles.css` và áp dụng cho `AiPracticeAndTutorScreen.tsx` & `FocusShiftScreen.tsx`.
4. [x] Chạy pytest backend + Vitest + build Web PWA.
