# Spec T153 — iOS Safari PWA & Separated Web BFF API

## Acceptance Criteria

- **AC-T153-01 (Tách riêng Web BFF API & Đồng bộ chung DB với Android):**
  - `services/ios_web_api/` chạy độc lập (cổng riêng `8010`, Dockerfile multi-stage non-root riêng), phân tầng `routers -> services -> repositories`, chuẩn response `{ "success": boolean, "data": ..., "error": ... }`, validation Pydantic ở rìa.
  - Dùng chung bảng `users`, `local_auth_accounts`, `alarms`, `alarm_sessions`, `attempts`, `xp_ledger`, `user_wallets`, `commitment_groups`, `commitment_group_members`, `commitment_group_invites`, `commitment_pet_care` và migration `0015_ios_alarm_sync_and_group_schedules` (`ios_alarm_sync_states`, `group_study_schedules`, `group_study_schedule_members`, `web_auth_handoffs`).
  - Có WebSocket `/ws/realtime` + Redis Pub/Sub đẩy thay đổi báo thức, lời mời hẹn học và trạng thái `"Đã dậy & hoàn thành"` theo thời gian thực.

- **AC-T153-02 (Cầu nối Phím tắt Đồng hồ iPhone & Deep-link mở bài tập):**
  - Tạo đúng chuỗi `shortcuts://run-shortcut?name=<Tên phím tắt>&input=text&text=<GIỜ>|<NHÃN>|<USER_ID>`.
  - Không báo giả `"Đã đồng bộ với Đồng hồ iPhone"` khi chưa xác nhận; phân biệt trung thực `Chưa cài trên iPhone` / `Chờ xác nhận trên iPhone` / `Đã đồng bộ với Đồng hồ iPhone` và xử lý trường hợp người dùng từ chối quyền chạy Phím tắt.
  - Khi mở URL `?action=start-challenge&alarmId=...`, chuyển thẳng vào màn hình làm thử thách học tập.

- **AC-T153-03 (Đủ 3 màn hình tối ưu cho iPhone/Safari + 4 trường hợp biên):**
  1. *Onboarding hướng dẫn cài trên iPhone:* Tự nhận diện iOS & `standalone`, minh họa trực quan 3 bước (Thêm ra MH chính kèm mã nối phiên 6 số + dynamic manifest để không mất đăng nhập; Cài Phím tắt + Chạy thử 1 lần; Tự động hóa mở lại web khi tắt chuông), ẩn/xem lại bất cứ lúc nào.
  2. *Báo thức & Hẹn nhau học chung:* Xem/tạo/bật/tắt báo thức cá nhân & lịch hẹn nhóm, nhận lời mời từ bạn bè Android/iOS bằng nút 1 chạm `"Nhận kèo & Cài báo thức iPhone"`, giải quyết trùng lịch `±15 phút` (Gộp chung / Lùi 15 phút / Thay lịch cũ).
  3. *Thử thách học tập một tay:* Nút bấm lớn không bị thanh Safari che (`safe-area-inset-bottom`), hỗ trợ đủ 3 dạng câu hỏi (Trắc nghiệm 4 lựa chọn, Đúng/Sai 4 ý, Điền đáp án ngắn), hoạt động cả khi mất mạng qua hàng đợi ngoại tuyến trên máy và tự đồng bộ bù idempotent khi có mạng, cập nhật `"Đã dậy & hoàn thành"` cho cả nhóm.

- **AC-T153-04 (100% ngôn ngữ tự nhiên & 0 tính năng giả):**
  - Cấm tuyệt đối các từ kỹ thuật trên giao diện (`Syncing`, `API`, `Engine`, `PWA Mode`, `Cache`, `Gemini`, `VNHSGE`, `MULTIPLE_CHOICE`, `WebSocket`, `Token`...).
  - Nút bấm ngắn gọn, mọi số liệu đều lấy từ DB/trạng thái thật.
