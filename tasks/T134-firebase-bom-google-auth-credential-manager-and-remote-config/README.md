# T134 — Tích Hợp Chuẩn Firebase Android BoM `35.2.0`, Native `FirebaseAuth` + `CredentialManager`, `Firebase Remote Config`, GIS 3P & Sửa Triệt Để Root-Cause `gemini-3.5-flash`

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. Cài đặt & cập nhật đầy đủ 15 bộ `firebase/agent-skills` toàn cục cho Antigravity và áp dụng chuẩn hướng dẫn từ `firebase-auth-basics`, `firebase-remote-config-basics` và `mindclock-android-native`.
  2. Nâng cấp `app/android/app/build.gradle.kts` lên **Firebase Android BoM `35.2.0`**, bổ sung `com.google.firebase:firebase-auth`, `com.google.firebase:firebase-config`, `com.google.firebase:firebase-analytics` (không gắn version lẻ khi dùng BoM) cùng `androidx.credentials:credentials:1.3.0`, `androidx.credentials:credentials-play-services-auth:1.3.0`, `com.google.android.libraries.identity.googleid:googleid:1.1.1`.
  3. Nối thật `Firebase.auth.signInWithCredential(GoogleAuthProvider.getCredential(...))` + `signOut` (`ClearCredentialStateRequest`) trong `GoogleAuthBridgeHandler.kt` và xác minh vân tay `SHA-1` (`FD:7C:A4:64:73:9F:AE:28:21:09:25:24:45:3E:D8:B4:FE:20:3C:94`) / `SHA-256` đã đăng ký trên Firebase `mindclock`.
  4. Thiết lập **Firebase Remote Config** trên Android (`res/xml/remote_config_defaults.xml`, `FirebaseRemoteConfigBridgeHandler.kt`, `remote_config.json`, `firebase.json` — chờ người dùng review `remote_config.json` trước khi `deploy --only remoteconfig`) và nạp chuẩn thẻ `<script id="gsi-client-script" src="https://accounts.google.com/gsi/client" async></script>` trên Web (`index.html` + `portal.js`).
  5. **Sửa triệt để Root-Cause AI giả / lệch chủ đề:** Xóa câu thuật toán cứng trong `portal.js`, chuyển toàn bộ backend AI từ `gemini-3.1-flash-lite` (timeout) / `gemini-2.5-flash` (`404`) sang **`gemini-3.5-flash`** (`thinkingLevel: low`, `HTTP 200` ~1.6s), giải bọc mảng JSON `[{"replyTextVi": "..."}]` và hiển thị nhãn minh bạch `Gemini AI (gemini-3.5-flash)`.
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày `05/12/2026`.
- **Phạm vi file đã cập nhật:**
  - Android & Flutter: `app/android/app/build.gradle.kts`, `app/android/app/src/main/kotlin/com/mindclock/app/{GoogleAuthBridgeHandler.kt,FirebaseRemoteConfigBridgeHandler.kt,MainActivity.kt}`, `app/android/app/src/main/res/xml/remote_config_defaults.xml`, `app/android/app/src/test/kotlin/com/mindclock/app/FirebaseAuthAndRemoteConfigContractTest.kt`, `app/lib/ui/features/personal_flow/view_models/personal_flow_view_model.dart`, `app/test/t134_firebase_google_auth_and_remote_config_test.dart`
  - Backend AI & Web: `services/api/app/{config.py,services/gemini_service.py,services/npc_dialogue_enhancer.py}`, `services/api/.env.example`, `services/api/app/web/{index.html,portal.js}`, `services/api/tests/test_t134_real_gemini_json_unwrap_and_models.py`, `game_godot/scripts/cafe_main_controller.gd`
  - Firebase & Docs: `firebase.json`, `remote_config.json`, `docs/00-start/01-hien-trang.md`, `tasks/T134-*/*`
- **Điểm tiếp tục:** Xem `handoff.md`.

## Cổng trước coding

- [x] Đã đọc `firebase-auth-basics`, `firebase-remote-config-basics`, `firebase-basics` và `mindclock-android-native`.
- [x] Đã xác minh `firebase-bom:35.2.0` trên Google Maven, vân tay `SHA-1`/`SHA-256` trên Firebase `mindclock` và benchmark live `gemini-3.5-flash`.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ (`AC-01..AC-05`).
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường.
- [x] Docs chuẩn (`01-hien-trang.md`) được cập nhật.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.
