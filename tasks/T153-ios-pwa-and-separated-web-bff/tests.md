# Tests T153

Ngày chạy: `2026-12-08` · Môi trường: `Windows 11 + Python 3.13.11 + Node v24.20.0 + Vitest 2.1.9 + Vite 6.0`

| TC | AC | Mô tả | Lệnh / Cách chạy | Kết quả |
| --- | --- | --- | --- | --- |
| TC-T153-01 | AC-T153-01 | Chung tài khoản & DB với Android: Đăng ký/đăng nhập ghi đúng `users` + `local_auth_accounts`, tạo báo thức ghi `alarms` + `ios_alarm_sync_states`, nối mã 6 số Safari → Màn hình chính (`handoff`) hoạt động 1 lần an toàn | `pytest services/ios_web_api/tests/test_t153_ios_web_bff.py -v` | **PASS** |
| TC-T153-02 | AC-T153-02, AC-T153-03 | Hẹn học nhóm & phát hiện trùng lịch `±15 phút` (`merge / shift_15m / replace`), sinh đúng URL `shortcuts://run-shortcut?name=MindClock_Alarm&input=text&text=HH:MM\|Nhãn\|USER_ID` và cập nhật trạng thái đồng bộ iPhone trung thực | `pytest services/ios_web_api/tests/test_t153_ios_web_bff.py -v` | **PASS** |
| TC-T153-03 | AC-T153-01, AC-T153-03 | Giải xong thử thách (Trắc nghiệm / Đúng-Sai / Trả lời ngắn) mở gợi ý 1 bước từ lần sai thứ 3, ghi idempotent `alarm_sessions` + `xp_ledger` + `commitment_pet_care` (`morning_challenge`), phát sự kiện WebSocket realtime `"Đã dậy & hoàn thành"` cho bạn cùng nhóm | `pytest services/ios_web_api/tests/test_t153_ios_web_bff.py -v` | **PASS** |
| TC-T153-04 | AC-T153-02..04 | React + TypeScript + Vite PWA unit/component tests & production build: nhận diện iOS vs `standalone`, deep-link `?action=start-challenge&alarmId=...`, hàng đợi nộp bù khi mất mạng, và quét `0` từ kỹ thuật bị cấm trên toàn bộ UI | `npm --prefix apps/ios-pwa test && npm --prefix apps/ios-pwa run build` | **PASS** (`4/4 passed`, `tsc -b && vite build` clean) |
