# Kế hoạch và kết quả kiểm thử T115

| ID | AC | Kịch bản | Kết quả mong đợi | Kết quả thực |
| --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Đăng ký với mail rác (`mailinator.com`, `yopmail.com`), gõ nhầm (`gmail.con`), và domain không MX (ở `production`) | Trả `422`, thông báo tiếng Việt rõ ràng; `@gmail.com` vẫn hợp lệ | PASS (`pytest test_t115` + live `https://api.ieltsoasis.site`: `mailinator->422`, `NXDOMAIN->422`, `@gmail.com->200` `04/12/2026`) |
| TC-02 | AC-02 | `POST /v1/auth/google` với token Google RS256 hợp lệ (`email_verified=true`) vs `email_verified=false` vs thiếu cấu hình | Hợp lệ trả `200` + liên kết/tạo `User`; chưa verified trả `401`; chưa cấu hình trả `503` | PASS (`test_t115_google_oauth_login_links_user_and_blocks_password_abuse` + `FirebaseAuthGateway.signInWithGoogleIdToken` `04/12/2026`) |
| TC-03 | AC-03 | Kiểm tra Web (`index.html`, `portal.js`, `GET /v1/auth/providers`) & Flutter (`RealEmailValidator`, `AuthScreen` nút Google, `FirebaseAuthGateway.signInWithGoogleIdToken`) | `pytest` + `flutter analyze` + `flutter test` PASS | PASS (`pytest 32 passed`, `flutter analyze 0 issues`, `flutter test 15/15 PASS` `04/12/2026`) |
| TC-04 | AC-01..03 | Rebuild Docker & kiểm tra live `https://api.ieltsoasis.site` (chặn mail rác thật `mailinator.com` -> `422`, tạo+xóa user `@gmail.com`, `/v1/auth/providers`) | Live PASS và cleanup sạch | PASS (`mailinator->422`, `NXDOMAIN->422`, `@gmail.com` roundtrip & `DELETE /v1/me` `202` `04/12/2026`) |
