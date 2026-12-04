# Tests & Verification Mapping (T127)

| AC | TC | Phạm vi kiểm tra | Trạng thái |
|---|---|---|---|
| AC1 | TC1 | `/v1/auth/providers` & `PersonalFlowViewModel.defaultFirebaseGoogleWebClientId` dùng Web Client ID mới `357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com` | PASS (`t115_real_email_and_google_login_test.dart` + `pytest`) |
| AC2 | TC2 | `firebase apps:create ANDROID`, `apps:android:sha:create` (SHA-1 & SHA-256) và `apps:sdkconfig` ghi mới `app/android/app/google-services.json` có `com.mindclock.app` (`client_type: 1` & `client_type: 3`) | PASS (`verified_clients` xác nhận `client_type: 1` + `client_type: 3`) |
| AC3 | TC3 | `FirebaseAuthGateway.signInWithGoogleIdToken` qua `accounts:signInWithIdp` + fallback `/v1/auth/google` + `refreshIdToken` `goog_` + giới hạn `alias[:32]` + Security Audit `firestore:databases:list` (`No databases found`) | PASS (`9/9` Flutter test + `5/5` Python test) |
| AC4 | TC4 | `check_docs_links.py`, `check_task_records.py`, `flutter build apk --release` nhúng `google-services.json` & `MINDCLOCK_GOOGLE_WEB_CLIENT_ID` mới | PASS (`app-release.apk`: `71,546,775` bytes / `68.2MB`, SHA256 `0962105EBB303407067EDC6719EA0535090D3FF512A7C6EBA6C4B58A06C2D36A`) |

## Nhật ký chạy lệnh (`2026-12-04`, Windows 11)

1. `npx -y firebase-tools@latest apps:create ANDROID "MindClock" --package-name=com.mindclock.app --project mindclock --json --non-interactive` -> `appId = 1:357973416738:android:94c90cdd25a3226505a37b`.
2. `npx -y firebase-tools@latest apps:android:sha:create 1:357973416738:android:94c90cdd25a3226505a37b FD:7C:A4:...` & `E4:AE:51:...` -> HTTP `200 OK`.
3. `npx -y firebase-tools@latest apps:sdkconfig ANDROID 1:357973416738:android:94c90cdd25a3226505a37b --out app/android/app/google-services.json --project mindclock --non-interactive` -> ghi mới đủ `client_type: 1` + `client_type: 3`.
4. `npx -y firebase-tools@latest firestore:databases:list --project mindclock --non-interactive` -> `No databases found`.
5. `Push-Location app; flutter analyze --no-pub ...; flutter test --no-pub test/t115_real_email_and_google_login_test.dart test/auth_onboarding_flow_test.dart` -> **No issues found!** & **9 passed**.
6. `services/api/.venv/Scripts/python.exe -m pytest -q services/api/tests/test_t115_real_email_and_google_auth.py services/api/tests/test_t109_web_portal_and_auth_sync.py` -> **5 passed**.
7. `flutter build apk --release --no-pub --dart-define=MINDCLOCK_API_BASE_URL=https://api.ieltsoasis.site --dart-define=MINDCLOCK_GOOGLE_WEB_CLIENT_ID=357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com` -> `app/build/app/outputs/flutter-apk/app-release.apk` (`71,546,775` bytes, SHA256 `0962105EBB303407067EDC6719EA0535090D3FF512A7C6EBA6C4B58A06C2D36A`).
