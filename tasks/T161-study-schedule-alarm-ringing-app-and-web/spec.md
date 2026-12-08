# Đặc tả nhiệm vụ — T161

## Tiêu chí nghiệm thu (Acceptance Criteria)

- **AC1 (Thẻ `Lịch hẹn giờ học` hiển thị nổi bật & lập lịch chuông báo thức thật trên Android):** Ngay trên `TodayScreen`, người dùng thấy rõ mục **`Lịch hẹn giờ học`**, đặt được giờ học theo môn với cơ chế reo chuông như báo thức (`AlarmMode.challenge` `isExtraChallenge: true` giải câu tắt chuông hoặc `AlarmMode.normal`), hiện đồng hồ đếm ngược tới giờ reo và có nút mở thẳng **`Hẹn học nhóm`** (`CommitmentGroupScreen`) đồng bộ chuông nhóm vào danh sách.
- **AC2 (Lịch tuần `DayScheduleTimelineCard` gắn chuông báo thức 1 chạm):** Thêm lịch học mới có tùy chọn tự đặt chuông reo đúng giờ; mỗi mục trong `Lịch tuần của bạn` có nút Chuông bật/tắt báo thức hệ thống Android thật tại đúng giờ & môn học đó mà không ghi đè `Báo thức Sáng Chính`.
- **AC3 (Thẻ `Lịch hẹn giờ học` & cơ chế reo chuông trên Web PWA):** Tab `Hẹn giờ & Nhóm` hiển thị rõ thẻ **`Lịch hẹn giờ học (Reo chuông vào bàn)`** (gồm lịch cá nhân & lịch hẹn nhóm đã nhận) có đếm ngược sống; đến giờ hẹn tự bật `WebAlarmRingerModal` (âm lượng tăng dần, rung, tự tắt sau 15 phút, thông báo hệ thống) cho phép mở câu hỏi tắt chuông hoặc vào thẳng bàn học đốt giờ.
- **AC4 (Ngôn ngữ tự nhiên 100% & Không làm gãy test cũ):** Mọi nhãn UI ngắn gọn đời thường cho học sinh (`0` thuật ngữ kỹ thuật), toàn bộ test Flutter & Web PWA PASS, cập nhật ngay lên link tạm Docker và xuất lại Release APK.
