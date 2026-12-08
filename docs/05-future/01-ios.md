# iOS sau Android P0

**Trạng thái:** roadmap, chưa có iOS build/AlarmKit test. Android là release đầu theo [lộ trình](../00-start/02-lo-trinh.md). Chỉ mở task iOS khi Android alarm/an toàn đã qua máy thật, có người phụ trách Mac/Xcode/iPhone và nhu cầu người dùng rõ.

## Ranh giới tính năng

Flutter UI/domain/data có thể tái dùng, nhưng alarm là tích hợp OS riêng; không suy rằng MethodChannel/Kotlin Android chuyển sang iOS. Phải kiểm API/phiên bản iOS mục tiêu và khả năng AlarmKit/notification hiện hành từ tài liệu Apple tại lúc code. Không hứa app có thể khóa nút Dừng hệ thống, tự mở khóa máy, chặn gỡ app hoặc cưỡng chế như Android. Dừng/thoát theo OS và đường an toàn của app vẫn rõ.

## Việc phải làm trước khi tuyên bố iOS chạy

1. Chọn phiên bản iOS hỗ trợ, thiết bị thật/Mac/Xcode, quyền/signing; lập bảng feature parity và giới hạn OS bằng nguồn chính thức cập nhật.
2. Viết platform alarm/notification/audio bridge riêng, fallback khi quyền bị từ chối, local offline và Dừng an toàn theo khả năng iOS. Tách adapter để PRD không giả hai OS giống nhau.
3. Kiểm onboarding/permission, background/khóa màn, reboot/timezone, âm/rung, accessibility/VoiceOver, account deletion, privacy; test iPhone thật và App Review policy.
4. Sửa UX/copy cho khác biệt iOS, không copy màn Android hoặc web rồi gọi đủ. Mỗi giới hạn phải nói thật trước release.

PvP/AI dùng chung server contract khi đủ điều kiện nhưng chỉ là nhánh sau. Nếu iOS không thể đáp ứng một AC báo thức, thu hẹp hoặc thay đổi PRD iOS rõ ràng; không ẩn khác biệt trong mock.

## Tích hợp Apple Store MCP (`cristianoaredes/mcp-apple-store`) & TestFlight CI

- Mẫu cấu hình MCP lưu tại [`.mcp.apple-store.example.json`](../../.mcp.apple-store.example.json) kết nối trực tiếp App Store Connect API & StoreKit 2 (`69+` tools quản lý TestFlight builds, beta groups, metadata, provisioning & App Review).
- Khi kích hoạt ở máy phát triển có tài khoản Apple Developer, nạp `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_KEY_ID`, đường dẫn khóa `.p8` (`AuthKey_*.p8`) và `APP_STORE_APP_ID` (cho `com.mindclock.app`) — không commit khóa `.p8` hay key lên Git.
- Pipeline CI macOS tại [`.github/workflows/ios-testflight.yml`](../../.github/workflows/ios-testflight.yml) dùng `--dart-define=MINDCLOCK_API_BASE_URL=https://api.ieltsoasis.site` (khớp mặc định release trong `app/lib/app.dart`) để đồng bộ chung PostgreSQL với Android & Web Portal.

## Phiên bản Web App (PWA tối ưu cho iPhone/Safari) & Web BFF tách riêng (`T153`)

- **Kiến trúc tách cơ sở nhưng chung Database thời gian thực với Android:**
  - **Web BFF API riêng:** [`services/ios_web_api/`](../../services/ios_web_api/app/main.py) (cổng `8010`, multi-stage non-root `Dockerfile`, phân tầng `routers -> services -> repositories`) kết nối chung PostgreSQL 16 + Redis 7 của bản Android.
  - **Frontend PWA riêng:** [`apps/ios-pwa/`](../../apps/ios-pwa/src/App.tsx) (React + TypeScript + Vite PWA + Service Worker `sw.js`, cổng `8088` qua Nginx non-root), triển khai qua [`deploy/selfhost/docker-compose.ios-web.yml`](../../deploy/selfhost/docker-compose.ios-web.yml).
- **Giới hạn OS trung thực & Cầu nối Đồng hồ iPhone:**
  - Dùng URL Scheme `shortcuts://run-shortcut?name=MindClock_Alarm&input=text&text=HH:MM|Nhãn|USER_ID` để người dùng tạo báo thức thật trong ứng dụng **Đồng hồ** mặc định của iPhone (không hứa khóa cứng hệ thống iOS).
  - Chỉ hiển thị *"Đã đồng bộ với Đồng hồ iPhone"* sau khi xác nhận, hỗ trợ tự mở ngược `/?action=start-challenge&alarmId=...` khi tắt chuông, giữ phiên đăng nhập giữa Safari và biểu tượng Màn hình chính qua manifest động + mã 6 số 15 phút, và cho phép làm bài ngoại tuyến tự gửi bù khi có mạng.
