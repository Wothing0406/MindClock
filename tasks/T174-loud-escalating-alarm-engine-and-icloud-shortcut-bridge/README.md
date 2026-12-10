# T174 — Bộ chuông báo thức tăng dần âm lượng thật (WAV Media + Compressor 20%→100%), cầu nối iCloud Phím tắt chuẩn `phimtat.vn` & xử lý Cloudflare Challenge cho Android

- **Trạng thái:** `done`
- **Owner:** AI Agent
- **Created:** 2026-12-10
- **Roadmap Slice:** R1 / Loud Progressive Alarm Audio, iOS Signed iCloud Shortcut Bridge & Android Cloudflare Guidance

## Mục tiêu
1. Xây bộ phát chuông báo thức thật (`alarmSirenEngine`) kết hợp WAV PCM 16-bit trên kênh HTML5 `<audio>` (tự mở khóa ngay từ cú chạm đầu tiên + giữ `WakeLock`) và bộ chuông đa hài nén âm lượng tăng dần từ `20% → 100%` công suất loa, sửa khóa `firedKey` kèm `revision` để đặt giờ thử kêu ngay đúng giây `:00`.
2. Loại bỏ hoàn toàn mọi liên kết tải file `.shortcut` nhị phân chưa ký ở cả backend (`alarm_group_service.py`, `routers.py`) và frontend; bổ sung API lưu liên kết `https://www.icloud.com/shortcuts/...` dùng chung toàn hệ thống (mở 1 chạm vào thẳng ứng dụng Phím tắt giống `phimtat.vn`), hồ sơ WebClip `.mobileconfig` cài biểu tượng 1 chạm, và xử lý fallback rõ ràng cho mọi nút `Cài chuông iPhone` trên Dashboard / Nhóm học.
3. Chặn gọi lặp 2 lần khi gặp `CF_BROWSER_CHECK` trong `firebase_auth_gateway.dart` và nêu chính xác thao tác tắt `Under Attack Mode` / tạo `Skip Rule` `/v1/*` trên Cloudflare.
