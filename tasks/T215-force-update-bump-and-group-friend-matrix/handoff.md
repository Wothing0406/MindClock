# Handoff — T215

- **Trạng thái:** `done`
- **Ngày hoàn tất:** 2026-12-28
- **Tóm tắt thay đổi:**
  - **Force Update đồng bộ (`2026.12.28-t215` / `mindclock-ios-shell-v20` / `0.3.1+4`):** cập nhật `apps/ios-pwa/{vite.config.ts,src/lib/updateChecker.ts,public/sw.js}`, `services/api/app/routes/v1.py`, `services/ios_web_api/app/routers.py`, `app/pubspec.yaml`, và 2 test (`test_t191`, `t173`). Build & deploy lại `api`, `ios-web-api`, `ios-pwa`, và APK `0.3.1+4` (`92,535,742` B).
  - **Chấp nhận / từ chối lời mời kết bạn trong Nhóm giữ chuỗi:** bổ sung mục `Lời mời kết bạn` ngay trong `CommitmentGroupsModal.tsx` (Web) và `CommitmentGroupScreen` (Flutter); sau khi `Đồng ý` tự nạp lại danh sách bạn bè để mời vào nhóm.
  - **Upload ma trận thẳng vào Nhóm học:** sửa `handleConfirmDraft()` (`ExamMatrixVaultPanel.tsx`) và `_confirmDraft()` (`exam_matrix_vault_screen.dart`) tự gọi `share-to-group` ngay khi xác nhận trong tab `Nhóm học` và giữ nguyên ở tab `Nhóm`.
- **Kiểm thử (2026-12-28):**
  - `pytest services/api/tests/test_t191_force_update_backup_and_daily_pick.py`: `1/1 passed`.
  - Web PWA: `t185`, `t173`, `iosPwa` `9/9 passed`, `tsc -b` + `vite build` (`4.11s`).
  - Flutter: `flutter analyze` `No issues found!`, `t213_exam_matrix_vault_test.dart` `2/2 passed`, `flutter build apk --release` `88.2MB` (`92,535,742` B).
  - Live VPS `100.127.204.9`: `selfhost-api-1`, `selfhost-ios-web-api-1`, `selfhost-ios-pwa-1` đều `healthy`; `/api/v1/app-version` & `/v1/app-version` trả `2026.12.28-t215`, `androidVersionName: 0.3.1`, `androidVersionCode: 4`; `/download/mindclock-android.apk` `HTTP 200` (`92,535,742` B).
- **Rủi ro / Việc cần làm trên Cloudflare Dashboard:**
  - `selfhost-tunnel-1` đang chạy bình thường bằng `CLOUDFLARED_TUNNEL_TOKEN`, nhưng VPS không có `CF_API_TOKEN` nên agent không tự sửa rule trên Cloudflare Dashboard. Cần chủ domain vào Cloudflare Dashboard tắt Managed Challenge/Turnstile và đặt `Cache Level: Bypass` cho `/api/*`, `/v1/*`, `/download/*`, `/sw.js`, `/godot-cafe/index.*` để app Android/PWA không bị chặn khi kiểm bản cập nhật hoặc tải APK.
  - Chưa test bấm tay trên máy Android thật (`adb devices` trống).
- **Điểm tiếp tục chính xác:** Kiểm tra WAF/Cache Rules trên Cloudflare Dashboard cho `mindclock.online` và cài thử APK `0.3.1+4` lên điện thoại Android thật.
