# Tests & Bug-Check Plan — T187

| TC | Maps to | Kịch bản kiểm thử & Rủi ro bug | Status |
|---|---|---|---|
| TC-1 | AC-1 | Test `validate_latex_delimiters` phát hiện dấu `$` lẻ, `\text` biến thành tab `\t` lỗi | planned |
| TC-2 | AC-2 | Câu `CONG_NGHE_CN` nối sao Y → sinh `three_phase_circuit` đúng nhãn `U_d`, `U_p` | planned |
| TC-3 | AC-2 | Câu `CONG_NGHE_NN` có `pH = 4,2` → sinh `ph_scale_bar` đánh dấu vùng chua | planned |
| TC-4 | AC-2 | Câu chữ thuần không nhắc hình/đồ thị/mạch → `diagramSpec == null` (chống bug dư hình) | planned |
| TC-5 | AC-3 | Render trên `390px` sáng/tối: nút `>= 48px`, không tràn ngang, zero tech jargon | planned |
