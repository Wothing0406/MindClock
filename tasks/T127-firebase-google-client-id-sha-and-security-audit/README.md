# T127 — Cập nhật Google Web Client ID mới (`357973416738-f7tjs...`), Đăng ký Android App `com.mindclock.app` + SHA-1/SHA-256 lên Firebase & Audit Bảo mật Auth

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Cập nhật Google Web Client ID mới (`357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com`):**
     - Cập nhật `services/api/.env` (`GOOGLE_OAUTH_CLIENT_ID` mới + giữ `GOOGLE_OAUTH_CLIENT_IDS` tương thích chuyển tiếp), `services/api/.env.example`, `app/.env` (`MINDCLOCK_GOOGLE_WEB_CLIENT_ID` + `MINDCLOCK_FIREBASE_WEB_API_KEY` thật thay placeholder), `app/.env.example`.
     - Đặt fallback mặc định công khai `357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com` trong [`personal_flow_view_model.dart`](../../app/lib/ui/features/personal_flow/view_models/personal_flow_view_model.dart) khi `/v1/auth/providers` tạm offline để Credential Manager trên Android luôn có đúng `serverClientId`.
  2. **Đăng ký `com.mindclock.app` + SHA-1 / SHA-256 trực tiếp trên Firebase Project `mindclock` (`firebase-auth-basics`):**
     - Tạo Android App `com.mindclock.app` trên Firebase project `mindclock`, đăng ký SHA-1 (`FD:7C:A4:64:73:9F:AE:28:21:09:25:24:45:3E:D8:B4:FE:20:3C:94`) và SHA-256 (`E4:AE:51:EB:2E:E9:70:A0:04:CA:B6:4A:08:4F:CA:76:18:6C:A2:2B:95:2A:BA:EB:70:BF:E6:9D:F1:C6:04:F7`), tải `app/android/app/google-services.json` mới (có đủ `oauth_client` loại `1` Android + loại `3` Web Client ID) và cập nhật [`firebase.json`](../../firebase.json).
  3. **Hỗ trợ xác thực trực tiếp qua Firebase Identity Toolkit `accounts:signInWithIdp` + Sửa Refresh Token `goog_` & Audit Bảo mật (`firebase-security-rules-auditor`):**
     - Nâng cấp [`firebase_auth_gateway.dart`](../../app/lib/data/services/firebase_auth_gateway.dart): gọi `accounts:signInWithIdp` (`providerId=google.com`) khi đã cấu hình `firebaseWebApiKey` (fallback sang `/v1/auth/google` khi offline Firebase hoặc test nội bộ), và sửa `refreshIdToken()` hỗ trợ cả `goog_` lẫn Firebase `securetoken`.
     - Rà soát bảo mật theo checklist `firebase-security-rules-auditor`: xác nhận Firebase `mindclock` không mở Firestore/Storage công khai (`No databases found`), giới hạn độ dài `alias`/`idToken` chống DoS, kiểm tra chặt `iss`/`aud`/`email_verified` và quyền sở hữu từ token (`owner` deny-all).
- **Nguồn yêu cầu:** User (`2026-12-04`) gửi Web Client ID mới kèm `/firebase-auth-basics` & `/firebase-security-rules-auditor`.
- **Chủ sở hữu/reviewer:** AI + QuangDev.
- **Source refs đã đọc:** `firebase_auth_basics/SKILL.md`, `firebase_security_rules_auditor/SKILL.md`, `firebase.json`, `.firebaserc`, `app/.env`, `services/api/app/routes/auth.py`, `services/api/app/auth/verify_token.py`, `app/lib/data/services/firebase_auth_gateway.dart`, `app/lib/ui/features/personal_flow/view_models/personal_flow_view_model.dart`.

## Cổng trước coding

- [x] Đã đọc đủ 2 skill `firebase-auth-basics` & `firebase-security-rules-auditor`.
- [x] Đã kiểm tra Firebase project `mindclock` (`357973416738`): phát hiện trước đó chỉ có `MyClock.app`, chưa đăng ký `com.mindclock.app` + SHA-1, và không có Firestore DB mở.
- [x] `spec.md`, `plan.md`, `tests.md` có đủ AC ↔ TC mapping.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đủ.
- [x] `plan.md` đánh dấu thật.
- [x] `tests.md` ghi kết quả thật (`pytest`, `flutter analyze`, `flutter test`, `flutter build apk --release`).
- [x] Docs chuẩn & `handoff.md` cập nhật kèm SHA push `origin/main`.
