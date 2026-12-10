# Spec — T174

## Acceptance Criteria
- **AC1 (Loud Progressive Alarm Volume 20% → 100%):** Mở khóa sẵn kênh `<audio>` WAV + `AudioContext` từ thao tác chạm đầu tiên, giữ `WakeLock` khi có chuông bật, đến giờ tự phát chuông liên tục tăng dần âm lượng từ `20%` lên `100%` (hiển thị thanh phần trăm âm lượng trực quan + nút `Kêu thử tăng âm`), đặt lại giờ chuông cùng ngày vẫn reo chính xác nhờ gắn `revision`.
- **AC2 (Zero Unsigned `.shortcut` Downloads & Live iCloud Link Bridge):** `build_shortcut_config` không bao giờ trả `/api/v1/shortcuts/file/*.shortcut` làm `icloudInstallUrl`; quản trị viên/người dùng có thể lưu link `https://www.icloud.com/shortcuts/<id>` trực tiếp qua `POST /api/v1/shortcuts/icloud-link` để toàn bộ nút cài phím tắt mở thẳng ứng dụng Phím tắt iOS 1 chạm như `phimtat.vn`; nút `Cài chuông iPhone` ở `TodayDashboardScreen` và `CommitmentGroupsModal` có phản hồi rõ ràng khi máy chưa cài phím tắt.
- **AC3 (Android Cloudflare Challenge Handling):** `FirebaseAuthGateway` không gọi lặp backend lần 2 khi đã nhận `CF_BROWSER_CHECK` và thông báo đúng vị trí `Under Attack Mode` / `Security Rules` trên Cloudflare.
