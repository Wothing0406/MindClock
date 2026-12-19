# Đặc tả T187 — Hình Minh Họa LaTeX 1-1 & Thẻ Câu Hỏi Dịu Mắt

## Mục tiêu & Bất biến Logic
- **Không chép nguyên văn đề cương:** lấy dạng bài/mức độ từ Ma trận để sinh **biến thể mới chuẩn LaTeX** (đổi bối cảnh, số liệu, kiểm 1 đáp số duy nhất).
- **Sinh hình vector khớp 1-1 với đề (`diagram_spec_service.py` + `QuestionDiagramCard.tsx`):**
  - Mở rộng `three_phase_circuit` (nối sao Y / tam giác Δ cho `CONG_NGHE_CN`) và `ph_scale_bar` (thang pH đất/ao nuôi cho `CONG_NGHE_NN`).
  - Giữ & kiểm nghiêm ngặt các hình đã có (`cylinder_cone`, `space_pyramid`, `space_oxyz`, `function_graph`).
  - Bắt buộc qua `validate_latex_delimiters()` và kiểm tham số trùng khớp 1-1 với `stem` trước khi xuất hình; nếu thiếu dữ kiện → ẩn hình thay vì đoán bừa.
- **Giao diện thẻ câu hỏi dịu mắt (`.mc-question-calm-card`):**
  - Light: nền giấy kem `#f7f7f2`, card `#fbfbf8`, teal dịu `#126f73`/`#e7f2ef`, hổ phách ấm `#d4891c`/`#fce6bc`.
  - Dark (học đêm): nền `#162238` (không đen gắt `#000`), chữ ngà `#f1f5fb`.
  - Nút đáp án tối thiểu `48px` dễ bấm 1 tay ở `390px`, công thức KaTeX thoáng (`line-height: 1.65`), lời giải tách từng dòng riêng biệt.

## Acceptance Criteria
- **AC-1:** Mọi câu biến thể Toán/Lí/Hóa/Công nghệ vượt qua `validate_latex_delimiters()` (không gãy dấu `$`, `\t` tab lỗi).
- **AC-2:** `three_phase_circuit` và `ph_scale_bar` render SVG sắc nét trên Web PWA, ẩn hình khi đề không có dữ kiện tương ứng.
- **AC-3:** UI thẻ câu hỏi đạt tương phản dễ đọc cả sáng/tối trên mobile `390px`, không tràn ngang, không từ kỹ thuật.
