# Spec T127 — Google Web Client ID mới, Provisioning Android SHA-1/SHA-256 trên Firebase & Security Audit

## Acceptance Criteria

- **AC1 (Cập nhật Google Web Client ID mới đồng bộ Backend, Web & Flutter):**
  - `services/api/.env` (local gitignored) đặt `GOOGLE_OAUTH_CLIENT_ID=357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com` và `GOOGLE_OAUTH_CLIENT_IDS` giữ tương thích; `services/api/.env.example` & `app/.env.example` ghi chú rõ biến `GOOGLE_OAUTH_CLIENT_ID` / `MINDCLOCK_GOOGLE_WEB_CLIENT_ID`; `app/.env` điền đủ biến local hợp lệ.
  - `PersonalFlowViewModel.signInWithGoogle` ưu tiên `--dart-define=MINDCLOCK_GOOGLE_WEB_CLIENT_ID` -> `/v1/auth/providers` -> fallback `357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com` khi backend tạm offline.

- **AC2 (Đăng ký `com.mindclock.app` + SHA-1/SHA-256 trên Firebase `mindclock` & cập nhật `google-services.json`):**
  - Firebase project `mindclock` có Android App `com.mindclock.app` kèm SHA-1 `FD:7C:A4:64:73:9F:AE:28:21:09:25:24:45:3E:D8:B4:FE:20:3C:94` và SHA-256 `E4:AE:51:EB:2E:E9:70:A0:04:CA:B6:4A:08:4F:CA:76:18:6C:A2:2B:95:2A:BA:EB:70:BF:E6:9D:F1:C6:04:F7`.
  - `app/android/app/google-services.json` (gitignored) tải mới từ Firebase SDK config có `oauth_client` đầy đủ (`client_type: 1` & `client_type: 3`); `firebase.json` cập nhật đúng `appId` của `com.mindclock.app`.

- **AC3 (Firebase Identity Toolkit `accounts:signInWithIdp`, Refresh Token & Security Audit):**
  - `FirebaseAuthGateway.signInWithGoogleIdToken` hỗ trợ xác thực qua Firebase Identity Toolkit `accounts:signInWithIdp` (`providerId=google.com`) khi có `firebaseWebApiKey`, đồng thời fallback sang `/v1/auth/google`; `refreshIdToken()` xử lý đúng cả `loc_`/`goog_` lẫn Firebase `securetoken`.
  - Giới hạn chặt kích thước `alias` (`<= 32` ký tự lưu DB) và `idToken` (`<= 8192` ký tự) ở `/v1/auth/google`; xuất báo cáo đánh giá theo checklist `firebase-security-rules-auditor`.

- **AC4 (Verification & Product Build):**
  - Đạt `pytest`, `flutter analyze --no-pub`, `flutter test --no-pub`, `check_docs_links.py`, `check_task_records.py`, và xuất lại `app-release.apk` đã tích hợp `google-services.json` + Web Client ID mới.
