# Handoff T127

- **Trạng thái:** `done`
- **Tóm tắt thay đổi:**
  - **Provisioning Firebase `mindclock` (`357973416738`):** Tạo chính thức Android App `com.mindclock.app` (`1:357973416738:android:94c90cdd25a3226505a37b`), đăng ký cả `SHA-1` (`FD:7C:A4:64:73:9F:AE:28:21:09:25:24:45:3E:D8:B4:FE:20:3C:94`) và `SHA-256` (`E4:AE:51:EB:2E:E9:70:A0:04:CA:B6:4A:08:4F:CA:76:18:6C:A2:2B:95:2A:BA:EB:70:BF:E6:9D:F1:C6:04:F7`), ghi mới `app/android/app/google-services.json` (có đủ `client_type: 1` Android OAuth Client + `client_type: 3` Web Client ID mới) và cập nhật `firebase.json`.
  - **Đồng bộ Google Web Client ID mới (`357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com`):** Cập nhật `services/api/.env`, `services/api/.env.example`, `app/.env`, `app/.env.example`, và đặt fallback `defaultFirebaseGoogleWebClientId` trong `PersonalFlowViewModel`.
  - **Firebase Identity Toolkit `signInWithIdp` & Security Audit:** `FirebaseAuthGateway.signInWithGoogleIdToken` gọi trực tiếp `accounts:signInWithIdp` (`providerId=google.com`) khi có `firebaseWebApiKey` (fallback `/v1/auth/google`), sửa `refreshIdToken` hỗ trợ `goog_`, cắt `alias[:32]` ở backend và xác nhận Firebase `mindclock` không mở Firestore công khai (`No databases found`).
- **Test & APK (`2026-12-04`, Windows 11):**
  - `flutter analyze --no-pub`: **0 issues** · `flutter test` (`t115`, `auth_onboarding_flow_test`): **9 passed** · `pytest`: **5 passed**.
  - `app/build/app/outputs/flutter-apk/app-release.apk` (đã chép sang `dist/apk/mindclock-release.apk`): `71,546,775` bytes (`68.2MB`), SHA256 `0962105EBB303407067EDC6719EA0535090D3FF512A7C6EBA6C4B58A06C2D36A`.
- **Rủi ro & Lưu ý:**
  - Nếu triển khai Web lên tên miền riêng (`api.ieltsoasis.site`), đảm bảo `api.ieltsoasis.site` nằm trong **Firebase Console > Authentication > Settings > Authorized domains** và **Google Cloud Console > OAuth 2.0 Web Client > Authorized JavaScript origins**.
- **Điểm tiếp tục chính xác:**
  - Cài `app/build/app/outputs/flutter-apk/app-release.apk` lên điện thoại Android thật để bấm **Tiếp tục với Google** ngay (không cần thêm SHA-1 thủ công nữa) và khởi động lại Docker (`docker compose up -d --build api`) khi mở máy chủ Web.
- **Git / Remote:** Đã commit & push lên `origin/main` (commit code `b8242a9`).
