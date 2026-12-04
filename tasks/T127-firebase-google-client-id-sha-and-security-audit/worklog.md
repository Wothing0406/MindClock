# Worklog T127

## 2026-12-04 — Provisioning Firebase `com.mindclock.app` + SHA-1/SHA-256, Web Client ID Mới & Security Audit

1. **Nguyên nhân gốc & Provisioning Firebase (`firebase-auth-basics`):**
   - Trước `T127`, dự án Firebase `mindclock` (`357973416738`) chỉ có app `MyClock` (`packageName = MyClock.app`, `1:357973416738:android:5e09df39793b206a05a37b`), chưa có `com.mindclock.app` và chưa có SHA-1/SHA-256 nên Google Play Services sẽ từ chối cấp ID Token (`10: DEVELOPER_ERROR`).
   - Đã chạy non-interactive qua `firebase-tools`:
     - `apps:create ANDROID "MindClock" --package-name=com.mindclock.app --project mindclock` -> tạo `1:357973416738:android:94c90cdd25a3226505a37b`.
     - `apps:android:sha:create` đăng ký đủ `SHA-1` (`FD:7C:A4:64:73:9F:AE:28:21:09:25:24:45:3E:D8:B4:FE:20:3C:94`) và `SHA-256` (`E4:AE:51:EB:2E:E9:70:A0:04:CA:B6:4A:08:4F:CA:76:18:6C:A2:2B:95:2A:BA:EB:70:BF:E6:9D:F1:C6:04:F7`).
     - `apps:sdkconfig ANDROID` ghi mới `app/android/app/google-services.json` (gitignored) chứa đủ `client_type: 1` (`357973416738-ss5b81e0bs58pghi55lunfirkvbk5hs9...`) và `client_type: 3` (`357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com`).
     - Cập nhật `firebase.json`, `services/api/.env`, `services/api/.env.example`, `app/.env`, `app/.env.example`.

2. **Tích hợp `accounts:signInWithIdp` & Fallback Web Client ID:**
   - Trong `FirebaseAuthGateway.signInWithGoogleIdToken`, gọi trực tiếp Firebase Identity Toolkit `accounts:signInWithIdp` (`providerId=google.com`) khi đã cấu hình `firebaseWebApiKey` (user xuất hiện ngay trên tab Firebase Console > Authentication > Users kể cả khi tunnel backend local đang tắt), đồng thời fallback sang `/v1/auth/google`.
   - Sửa `refreshIdToken()` hỗ trợ làm mới cả phiên `loc_`/`goog_` lẫn Firebase `securetoken`.
   - Trong `PersonalFlowViewModel.signInWithGoogle`, thêm fallback `defaultFirebaseGoogleWebClientId = '357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com'`.

3. **Security Audit (`firebase-security-rules-auditor`):**
   - Kiểm tra `firestore:databases:list --project mindclock` -> `No databases found` (không lộ dữ liệu qua Firestore test-mode công khai; toàn bộ dữ liệu online nằm trên PostgreSQL sau tầng xác thực Bearer RS256/HS256, owner-from-token deny-all).
   - Cắt ngắn `(payload.alias or '').strip()[:32]` ở `/v1/auth/google` đồng bộ với `/v1/auth/register` và `AuthGoogleRequest(max_length=4096, extra='forbid')`.
