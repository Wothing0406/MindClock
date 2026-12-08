# Bàn giao nhiệm vụ T153

- **Trạng thái cuối:** `done`
- **Tóm tắt thay đổi:**
  1. **Tách riêng cơ sở Web BFF API (`services/ios_web_api/`) & Frontend React + TypeScript + Vite PWA (`apps/ios-pwa/`):**
     - Bổ sung migration [`0015_ios_alarm_sync_and_group_schedules.py`](../../services/api/alembic/versions/0015_ios_alarm_sync_and_group_schedules.py) (`ios_alarm_sync_states`, `group_study_schedules`, `group_study_schedule_members`, `web_auth_handoffs`) nối trực tiếp cùng PostgreSQL 16 & Redis 7 của bản Android.
     - `services/ios_web_api/` tuân thủ Clean Architecture (`routers -> services -> repositories`), response envelope `{ success, data, error }`, batch JOIN/IN không N+1, phân trang cursor, xác thực `scrypt` + `HS256` dùng chung tài khoản với Android và đẩy sự kiện thời gian thực qua `/ws/realtime` + Redis Pub/Sub.
     - Đóng gói Multi-Stage `Dockerfile` (`non-root`, `.dockerignore`, `HEALTHCHECK`) cho cả 2 service và [`deploy/selfhost/docker-compose.ios-web.yml`](../../deploy/selfhost/docker-compose.ios-web.yml).
  2. **3 màn hình PWA tối ưu cho iPhone/Safari + Cầu nối Phím tắt Đồng hồ iPhone:**
     - *Onboarding 3 bước trực quan:* Tự nhận diện iOS & `standalone`, giữ phiên đăng nhập từ Safari sang biểu tượng Màn hình chính bằng manifest động + mã nối nhanh 6 số, nút *"Cài Phím tắt báo thức"* + *"Chạy thử 1 lần"*, hướng dẫn Tự động hóa mở lại web khi tắt chuông, cho phép ẩn và mở xem lại bất cứ lúc nào.
     - *Báo thức & Hẹn học chung:* Nút 1 chạm *"Nhận kèo & Cài báo thức iPhone"* (`shortcuts://run-shortcut?name=MindClock_Alarm&input=text&text=HH:MM|Nhãn|USER_ID`), giải quyết trùng lịch `±15 phút` (*Gộp chung* / *Lùi 15 phút* / *Thay lịch cũ*), hiển thị trạng thái đồng bộ Đồng hồ iPhone trung thực và trạng thái bạn bè *"Đã dậy & hoàn thành"* theo thời gian thực.
     - *Thử thách học tập một tay (`?action=start-challenge&alarmId=...`):* Đệm `safe-area-inset-bottom` tránh thanh điều hướng Safari, đủ 3 dạng câu hỏi (Trắc nghiệm 4 lựa chọn, Đúng/Sai 4 ý, Điền đáp số ngắn), làm bài ngay cả khi mất mạng và tự gửi bù idempotent khi có mạng.
- **Kiểm thử đã chạy (`2026-12-08`, Windows 11 + Python 3.13 + Node 24):**
  - `pytest services/ios_web_api/tests/test_t153_ios_web_bff.py -v`: `2/2 passed`
  - `npm --prefix apps/ios-pwa test`: `4/4 passed` (gồm kiểm tra `0` từ kỹ thuật bị cấm)
  - `npm --prefix apps/ios-pwa run build`: `tsc -b && vite build` thành công (`~61 KB` gzipped)
- **Rủi ro / lưu ý còn lại:** Điền link iCloud Shortcut thật vào biến `IOS_SHORTCUT_ICLOUD_URL` trong `.env` khi triển khai domain công khai (khi để trống, giao diện tự mở thẻ hướng dẫn 3 dòng tạo Phím tắt `MindClock_Alarm` ngay trên máy).
- **Điểm tiếp tục chính xác:** Khởi chạy `docker compose -f deploy/selfhost/docker-compose.selfhost.yml -f deploy/selfhost/docker-compose.ios-web.yml up -d --build` và gắn subdomain (VD: `ios.ieltsoasis.site`) qua Cloudflare Tunnel tới cổng `8088`.
- **Git:** Đã commit & push `40ff521` lên nhánh `main` (`origin/main`).
