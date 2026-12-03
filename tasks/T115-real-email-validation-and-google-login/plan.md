# Kế hoạch thực hiện T115

| Bước | Việc làm và file dự kiến | Trạng thái |
| --- | --- | --- |
| 1 | Tạo task T115 từ chuẩn `_template`, rà domain tests và model DB | [x] |
| 2 | Cập nhật `config.py`, `schemas.py`, `local_auth.py`, `verify_token.py`, `routes/auth.py`, `main.py` (chặn mail rác + DNS MX + `POST /v1/auth/google` + `GET /v1/auth/providers` + CSP cho Google GSI) | [x] |
| 3 | Cập nhật Web `index.html`, `portal.css`, `portal.js` (xác nhận mật khẩu, validation email thật realtime, nút Google Sign-In) & Flutter `real_email_validator.dart`, `firebase_auth_gateway.dart`, `personal_flow_view_model.dart`, `auth_screen.dart` | [x] |
| 4 | Viết & chạy test backend (`test_t115_real_email_and_google_auth.py`, `test_auth_jwt.py`, `test_t109...`) + `flutter analyze`/`flutter test`, rebuild Docker & verify live `https://api.ieltsoasis.site` + git push | [x] |
