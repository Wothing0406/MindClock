# Đặc tả T115 — Email Thật Không Mail Rác & Login with Google

## Acceptance Criteria
- **AC-01 (Chặn email rác / giả / gõ nhầm):**
  - Backend `/v1/auth/register` chặn ngay danh sách domain dùng 1 lần (`mailinator.com`, `tempmail.com`, `10minutemail.com`, `yopmail.com`, `guerrillamail.com`, ...), domain gõ nhầm (`gmail.con`, `gmai.com`, ...), và (khi `app_env != 'test'`) chặn domain giả `example.*`/`test.com` cũng như domain không có DNS MX record thật (HTTP `422 DISPOSABLE_EMAIL` / `INVALID_EMAIL_DOMAIN`).
  - Web UI & Flutter `RealEmailValidator` kiểm tra cú pháp chặt + chặn mail rác/gõ nhầm ngay phía client trước khi gọi mạng.
- **AC-02 (Backend Google Auth `POST /v1/auth/google` & `GET /v1/auth/providers`):**
  - `POST /v1/auth/google` xác minh RS256 ID token từ Google (`accounts.google.com` / `oauth2/v3/certs`) hoặc Firebase Google provider, kiểm tra `email_verified=true` và không thuộc mail rác, tạo/liên kết `User` + `LocalAuthAccount` (không cho đăng nhập bằng mật khẩu qua hash `google_oauth$...`) và trả `idToken` + `refreshToken` chuẩn hệ thống.
  - Từ chối bằng `401` nếu `email_verified=false` hoặc chữ ký sai, `503 GOOGLE_AUTH_NOT_CONFIGURED` nếu production chưa nạp Client ID.
- **AC-03 (Web Portal & Flutter Auth UI):**
  - Web `#auth-dialog` có trường xác nhận mật khẩu khi đăng ký, báo lỗi email rác realtime, và nút **Đăng nhập với Google** (Google Identity Services khi có `googleClientId`, thông báo rõ nếu chưa nạp Client ID).
  - Flutter `AuthScreen` dùng `RealEmailValidator` và có nút **Tiếp tục với Google** nối `PersonalFlowViewModel.signInWithGoogleIdToken` -> `FirebaseAuthGateway.signInWithGoogleIdToken` -> `POST /v1/auth/google`.
