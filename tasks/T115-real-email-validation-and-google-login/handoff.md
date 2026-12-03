# Bàn giao T115

- **Trạng thái cuối:** `done`
- **Commit & Remote đã xác minh:** nhánh `main`, commit `77edffa4ef393a5a48ac9b6bcc6a85e02d8dfc89` (`origin/main` khớp `77edffa`).
- **Thay đổi chính:**
  - `services/api/app/auth/{local_auth.py,verify_token.py}`, `services/api/app/{config.py,schemas.py,main.py}`, `services/api/app/routes/auth.py`: chuẩn hoá validator email thật (`validate_real_email`: chặn `~45` domain mail rác + `.invalid`/`.local`, cảnh báo typo `gmail.con`/`gmai.com`, kiểm tra DNS MX qua Google DoH khi non-`test`), thêm `GET /v1/auth/providers` và `POST /v1/auth/google` xác minh RS256 Google/Firebase ID Token (`email_verified=true`), tự liên kết/tạo `User` + `LocalAuthAccount` (`google_oauth$...`), mở CSP cho `https://accounts.google.com/gsi/`.
  - `services/api/app/web/{index.html,portal.css,portal.js}`: thêm cảnh báo mail rác realtime, ô xác nhận mật khẩu khi đăng ký, nút `Tiếp tục với Google` tích hợp Google Identity Services (`/v1/auth/providers` -> `/v1/auth/google`).
  - `app/lib/domain/services/{real_email_validator.dart,auth_session_gateway.dart}`, `app/lib/data/services/firebase_auth_gateway.dart`, `app/lib/ui/features/personal_flow/view_models/personal_flow_view_model.dart`, `app/lib/ui/features/guest_shell/views/auth_screen.dart`: đồng bộ `RealEmailValidator` và nút `Tiếp tục với Google` nối `/v1/auth/google`.
- **Kiểm chứng (`04/12/2026`):**
  - Backend `pytest`: `32 passed, 1 warning in 31.71s`.
  - Flutter: `flutter analyze --no-pub`: `0 issues`; `flutter test --no-pub` (4 file auth/email/Google): `15/15 PASS`.
  - Live `https://api.ieltsoasis.site`: `mailinator.com` → `422`, NXDOMAIN → `422`, `@gmail.com` đồng bộ DB + cleanup `DELETE /v1/me` `202` PASS.
- **Rủi ro / Giới hạn còn lại:**
  - Đăng nhập Google trên domain live (`googleEnabled=False`) và app mobile chưa bật hoàn toàn tới khi bạn nạp `GOOGLE_OAUTH_CLIENT_ID` (lấy từ Google Cloud Console với origin `https://api.ieltsoasis.site` và Android SHA-1 / iOS Bundle ID `com.mindclock.app`) vào `services/api/.env` + native channel Android/iOS.
  - Xác nhận email bằng mã OTP qua hòm thư (SMTP/Resend) chưa bật vì `.env` hiện chưa có SMTP credentials; hiện đang chặn từ gốc bằng domain rác + DNS MX + `email_verified` từ Google.
- **Điểm tiếp tục:** Kiểm tra `check_docs_links.py` & `check_task_records.py`, commit & push lên `origin/main` và ghi SHA vào đây.
