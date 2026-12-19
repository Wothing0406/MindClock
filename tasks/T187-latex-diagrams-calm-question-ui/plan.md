# Kế hoạch triển khai — T187 (chưa code)

1. Mở rộng `diagram_spec_service.py`: thêm `three_phase_circuit`, `ph_scale_bar`, và `_verify_diagram_matches_stem`.
2. Bổ sung renderer SVG tương ứng trong `apps/ios-pwa/src/components/QuestionDiagramCard.tsx`.
3. Thiết kế `.mc-question-calm-card` trong `apps/ios-pwa/src/styles.css` và áp dụng cho `MathText.tsx` / `AiPracticeAndTutorScreen.tsx`.
4. Kiểm thử visual & Vitest cho Light/Dark mode, `390px`, công thức phức tạp, và trường hợp ẩn hình khi thiếu dữ kiện.
