# Tests & Bug-Check Plan — T189

| TC | Maps to | Kịch bản kiểm thử & Rủi ro bug | Status |
|---|---|---|---|
| TC-1 | AC-1 | Tạo Chặng 6 ngày từ Ma trận 4 ô → 4 ngày đầu phủ ô trọng số cao/hổng, 2 ngày cuối trộn tổng hợp | planned |
| TC-2 | AC-2 | User A tạo kèo `Toán–Lí–Hóa` → User B cùng tổ hợp bấm `Nhận lịch cùng nhóm` → nhận đúng giờ + `matrixId` + `cellId` | planned |
| TC-3 | AC-2 | User C khác tổ hợp cố `enroll` vào kèo nhóm → bị chặn `403 TRACK_MISMATCH` | planned |
| TC-4 | AC-3 | User B đã có báo thức cùng khung giờ ±15p → trả cảnh báo `ALARM_CONFLICT` để user chọn giữ hay đổi giờ | planned |
| TC-5 | AC-4 | Gỡ/archive Ma trận cũ → tự tắt/gỡ toàn bộ lịch chuông gắn `matrixId` cũ | planned |
| TC-6 | AC-5 | Tắt mạng máy khách tới giờ hẹn → chuông local vẫn kêu & mở được câu hỏi cache của ngày đó | planned |
| TC-7 | AC-2 | Rời nhóm giữa Chặng → dừng nhận thông báo/chuông nhóm mới, không ảnh hưởng lịch học cá nhân | planned |
