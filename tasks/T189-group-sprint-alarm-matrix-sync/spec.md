# Đặc tả T189 — Nhóm Học Bài Hẹn Giờ & Đồng Bộ Báo Thức Theo Ma Trận

## Mục tiêu & Bất biến Logic
- **Ghép nhóm cùng tổ hợp:** Trước khi tạo/vào nhóm học chung, kiểm tra **cùng Khối lớp + cùng Tổ hợp môn** (`track_key`, tách rõ `CONG_NGHE_CN` và `CONG_NGHE_NN`) để mọi thành viên dùng chung 1 `matrixId`.
- **Tự rải lịch Chặng nhiều ngày (`3 / 5 / 7 ngày` hoặc tới `exam_date`):**
  - 1 người (chủ nhóm / người tạo kèo) chọn **Ma trận đã xác nhận** + **ngày kiểm tra** + **khung giờ hẹn cố định** + **thời lượng ca**.
  - `70%` số ca đầu: ưu tiên các ô Ma trận **tỷ trọng điểm cao / `Chưa đốt` / `Còn hổng`**.
  - `30%` số ca cuối (sát ngày thi): chuyển sang **trộn ngẫu nhiên đúng tỷ lệ Ma trận**.
- **Đồng bộ báo thức cả nhóm theo đúng ô Ma trận từng ngày:**
  - Ghim thẻ kèo lên phòng nhóm → mỗi thành viên bấm **`Nhận lịch cùng nhóm`** → app tự lập báo thức local (Android `AlarmRingService` / iOS Shortcut & `.ics` / Web PWA) mang theo `matrixId`, `sprintDay`, `subjectCode`, `cellId`.
  - **Bất biến offline:** Tới giờ, chuông vẫn reo local kể cả mất mạng/API lỗi/token hết hạn.
- **Luật sáng đèn bàn & giữ nhịp nhóm công bằng:**
  - Cửa sổ vào bàn hợp lệ: **15 phút đầu** từ giờ hẹn.
  - Ca nhóm đạt khi **≥ 60% thành viên** hoàn thành đủ: *mở khóa vào bàn → đốt đủ giờ → nộp đề ngắn cuối ca*.
  - Có nút **Xin dời ca chung** trước giờ hẹn tối thiểu 30p (tối đa 1–2 lần/tuần); **không thưởng chuỗi sau `23h30`**.
  - Khi thành viên tự bấm **Lưu kết quả & Gỡ Ma trận cũ**, các báo thức cũ liên kết `matrixId` đó được tự động gỡ/cập nhật sang Ma trận mới, không còn chuông cũ reo nhầm môn.

## Acceptance Criteria
- **AC-1:** Tạo Chặng nhóm từ 1 `matrixId` và tự phân bổ đủ danh sách ca (`70%` ô nặng điểm/còn hổng, `30%` tổng hợp).
- **AC-2:** Cả nhóm cùng tổ hợp bấm `Nhận lịch cùng nhóm` nhận đúng lịch báo thức gắn `matrixId` + `subjectCode` + `cellId` theo từng ngày.
- **AC-3:** Phát hiện và báo rõ **trùng giờ báo thức** (conflict) trước khi lập lịch mới.
- **AC-4:** Gỡ/đổi Ma trận → dọn sạch liên kết báo thức cũ của `matrixId` đó.
- **AC-5:** Mất mạng lúc chuông reo vẫn kêu bình thường trên Android local / offline deck.
