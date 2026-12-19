# Kế hoạch triển khai — T189 (chưa code)

1. Tạo model & bảng `study_sprints`, `study_sprint_days`, `group_alarm_enrollments` liên kết chặt `exam_matrices.id` và `commitment_groups.id`.
2. Xây service `sprint_scheduler_service.py` (tự rải lịch 70/30 tới `exam_date`, check `track_key`, phát hiện trùng giờ báo thức, dời ca chung, dọn chuông khi gỡ Ma trận).
3. Thêm endpoint API:
   - `POST /v1/groups/{group_id}/sprints` (tạo Chặng từ Ma trận đã xác nhận).
   - `POST /v1/sprints/{sprint_id}/enroll` (thành viên bấm `Nhận lịch cùng nhóm` → trả danh sách báo thức cần lập trên máy).
   - `POST /v1/sprints/{sprint_id}/reschedule` (`Xin dời ca chung` trước 30p).
   - `GET /v1/sprints/{sprint_id}/board` (trạng thái sáng đèn bàn & tiến độ nhóm realtime).
4. Nối đồng bộ báo thức local trên Android Flutter (`AlarmRingService`), iOS PWA (`iosBridge` / `.ics` / Web alarm) và hiển thị thẻ kèo trên phòng nhóm.
5. Chạy test timezone `Asia/Ho_Chi_Minh`, trùng giờ, lệch tổ hợp, rời nhóm, gỡ Ma trận cũ và offline alarm.
