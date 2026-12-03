# T115 — Xác thực Email Thật (Chặn Mail Rác / Sai Domain) & Thêm Phương thức Đăng nhập với Google

- **Trạng thái:** `done`
- **Mục tiêu:** Hoàn thiện luồng đăng ký/đăng nhập trên Backend, Web Portal và Flutter App:
  1. **Chặn email rác / giả / gõ nhầm:** Kiểm tra cú pháp RFC chặt, chặn danh sách domain email dùng 1 lần (`mailinator`, `tempmail`, `10minutemail`, `yopmail`, `guerrillamail`, `trashmail`, v.v.), cảnh báo lỗi gõ nhầm phổ biến (`gmail.con`, `gmai.com`, `yaho.com`, `hotmai.com`), chặn domain placeholder (`example.*`, `test.com`) & kiểm tra DNS MX thật (`dns.google/resolve?type=MX` có cache) ở môi trường non-`test`.
  2. **Đăng nhập bằng Google (`POST /v1/auth/google` + `GET /v1/auth/providers`):** Xác minh chữ ký RS256 Google OAuth2 ID Token (`oauth2/v3/certs`) hoặc Firebase Google ID Token (`securetoken`), kiểm tra `email_verified=true` + email thật, tự liên kết hoặc tạo mới tài khoản PostgreSQL dùng chung trên Web, Android và iOS.
  3. **Giao diện Web & App đồng bộ:** Web `#auth-dialog` có kiểm tra email rác realtime, ô xác nhận mật khẩu khi đăng ký (`AGENTS.md §3`) và nút **Tiếp tục với Google** tích hợp Google Identity Services (`gsi/client`, cập nhật CSP an toàn); Flutter `AuthScreen` có `RealEmailValidator` + nút **Tiếp tục với Google** nối `FirebaseAuthGateway.signInWithGoogleIdToken`.
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày `04/12/2026` (`/ponytail`).
- **Chủ sở hữu/reviewer:** AI Agent + Người phụ trách MindClock.
- **Phạm vi file dự kiến:** `services/api/app/{config.py,schemas.py,main.py}`, `services/api/app/auth/{local_auth.py,verify_token.py}`, `services/api/app/routes/auth.py`, `services/api/app/web/{index.html,portal.css,portal.js}`, `app/lib/domain/services/{real_email_validator.dart,auth_session_gateway.dart}`, `app/lib/data/services/firebase_auth_gateway.dart`, `app/lib/ui/features/personal_flow/view_models/personal_flow_view_model.dart`, `app/lib/ui/features/guest_shell/views/auth_screen.dart`, tests tương ứng & `docs/00-start/01-hien-trang.md`.
- **Source refs đã đọc:** `services/api/app/routes/auth.py`, `services/api/app/auth/{local_auth.py,verify_token.py}`, `services/api/app/db/models.py`, `app/lib/data/services/firebase_auth_gateway.dart`, `app/lib/ui/features/guest_shell/views/auth_screen.dart`.
- **Điểm tiếp tục:** Kiểm tra links/task records, commit & push lên `origin/main` và ghi SHA vào `handoff.md`.

## Cổng trước coding

- [x] Đã kiểm tra toàn bộ domain email test đang dùng trong `app/test` và `services/api/tests` để không phá test cũ.
- [x] Đã rà `LocalAuthAccount` schema (`db/models.py`) và `AuthSessionGateway` implementers.
- [x] Đã tạo `spec.md`, `plan.md`, `tests.md` trước khi sửa code.

## Cổng kết thúc

- [x] `pytest` (`32 passed`), `flutter analyze` (`0 issues`), `flutter test` (`15/15`), `check_docs_links.py`, `check_task_records.py` & live `https://api.ieltsoasis.site` PASS.
- [x] Chuẩn bị commit & push `origin/main`, ghi SHA vào `handoff.md`.
