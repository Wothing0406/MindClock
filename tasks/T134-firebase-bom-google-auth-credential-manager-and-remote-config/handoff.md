# Bàn giao nhiệm vụ — T134

- **Trạng thái cuối:** `done`
- **Commit & Nhánh từ xa:** `5c498bd` trên `origin/main` (đã xác minh push GitHub thành công).
- **Tóm tắt thay đổi:**
  1. **Firebase Agent Skills & SHA-1 Verification:** Cài đặt đủ 15 `firebase/agent-skills` cho Antigravity; xác minh `com.mindclock.app` trên Firebase `mindclock` đã gắn khớp 100% `SHA-1` (`FD:7C:A4:64:73:9F:AE:28:21:09:25:24:45:3E:D8:B4:FE:20:3C:94`), `SHA-256` (`E4:AE:51:EB:2E:E9:70:A0:04:CA:B6:4A:08:4F:CA:76:18:6C:A2:2B:95:2A:BA:EB:70:BF:E6:9D:F1:C6:04:F7`) và Web Client ID `357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com`.
  2. **Android Gradle BoM `35.2.0` + Native `FirebaseAuth` + `CredentialManager` + `Remote Config` + GIS 3P Web:** Nâng `app/android/app/build.gradle.kts` lên `firebase-bom:35.2.0` (`firebase-auth`, `firebase-config`, `firebase-analytics`, `credentials:1.3.0`, `googleid:1.1.1`); cập nhật `GoogleAuthBridgeHandler.kt`, `FirebaseRemoteConfigBridgeHandler.kt`, `remote_config_defaults.xml`, `remote_config.json`, `firebase.json`, `index.html`, `portal.js`.
  3. **Sửa Triệt Để Root-Cause AI Giả / Lệch Chủ Đề:** Xóa câu fallback giả AI trong `portal.js`; chuyển backend sang `gemini-3.5-flash` (`thinkingLevel: low`) + `gemini-flash-lite-latest` + `gemini-2.5-flash-preview-tts`; giải bọc mảng JSON `[{"replyTextVi": "..."}]` và hiển thị nhãn minh bạch `Gemini AI (gemini-3.5-flash)`.
- **Kiểm thử & Môi trường (`05/12/2026`, Windows 11):**
  - Live Google Gemini API (`ask_cafe_npc("cách tạo bảng html")` + `generate_socratic_help`): **`is_fallback=False`, `model=gemini-3.5-flash`**
  - `pytest` (NPC + `T1xx`): **`24 passed`**
  - `flutter analyze --no-pub`: **`0 issues`** · `flutter test` (`t134`, `t133`, `t132`, `t115`): **`9/9 PASS`** · `node --check portal.js`: **`PASS`**
  - Gradle `:app:testDebugUnitTest` (`FirebaseAuthAndRemoteConfigContractTest`): **`PASS`**
  - `dist/apk/mindclock-release.apk`: `88,572,086` bytes (`84.5 MB`), SHA256 `9AB8D2B8391F7B0EBECEE4243CECAB2F7C3E24E6CBC84F84F7F54655F88C6970`
- **Điểm cần người dùng quyết định / Điểm tiếp tục chính xác:**
  1. Kiểm tra file `remote_config.json` vừa chuẩn bị — nếu đồng ý các tham số mặc định, nhắn **"deploy"** để chạy `npx -y firebase-tools@latest deploy --only remoteconfig --project mindclock`.
  2. Trên VPS `api.ieltsoasis.site`, chạy `git pull origin main`, cập nhật `GEMINI_PRIMARY_MODEL=gemini-3.5-flash` trong `services/api/.env` của VPS và restart container FastAPI để toàn bộ AI trực tuyến chạy `gemini-3.5-flash` thật.
