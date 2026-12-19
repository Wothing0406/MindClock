# Tests & Bug-Check Plan — T186

| TC | Maps to | Kịch bản kiểm thử & Rủi ro bug | Status |
|---|---|---|---|
| TC-1 | AC-1 | Kiểm danh sách Boss đủ 12 môn, tách riêng `CONG_NGHE_CN` và `CONG_NGHE_NN` | planned |
| TC-2 | AC-2 | Hẹn `Vật lí` → cả 3 pha `unlock|mid_check|end_test` đều trả đúng câu `VAT_LY` từ `matrixId` | planned |
| TC-3 | AC-3 | Kiểm tra 1 ca 45p chỉ sinh `mid_check` đúng 1 lần; chọn `Đang làm giấy, trả lời sau` không mất chuỗi/điểm | planned |
| TC-4 | AC-4 | Ô Ma trận có `0` hoặc `1` lượt làm → `forecast` trả `insufficient_data`; đủ `>= 2` lượt trả khoảng điểm có căn cứ | planned |
| TC-5 | AC-2 | Đổi sang `matrixId` mới → chuông hôm sau lấy ngay câu từ Ma trận mới, không dính câu cũ | planned |
