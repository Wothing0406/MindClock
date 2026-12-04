# Kế hoạch thực hiện — T134

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Cài đặt 15 `firebase/agent-skills` cho Antigravity, kiểm tra `firebase-bom:35.2.0` trên Google Maven, đối chiếu `SHA-1`/`SHA-256` trên Firebase `mindclock` và tạo hồ sơ `T134` | `apps:android:sha:list` khớp 100%, 15 skills đã cài | [x] |
| 2 | Cập nhật `app/android/app/build.gradle.kts` lên `firebase-bom:35.2.0` + `firebase-auth` + `firebase-config` + Credential Manager; nâng cấp `GoogleAuthBridgeHandler.kt`, thêm `FirebaseRemoteConfigBridgeHandler.kt`, `remote_config_defaults.xml`, nối `MainActivity.kt` & `PersonalFlowViewModel.signOut()` | `:app:testDebugUnitTest` & `flutter analyze` `0 issues` | [x] |
| 3 | Chuẩn bị `remote_config.json` + `firebase.json`, nhúng GIS 3P trong `index.html` + `portal.js`, xóa câu giả AI trong `portal.js` và nối sống `gemini-3.5-flash` + giải bọc mảng JSON trong `gemini_service.py` | Live `ask_cafe_npc("cách tạo bảng html")` trả `is_fallback=False`, `pytest` `24 passed`, `node --check` PASS | [x] |
| 4 | Chạy unit test Kotlin + Flutter + Godot WebGL2 export, đóng gói `dist/apk/mindclock-release.apk`, cập nhật `01-hien-trang.md` + `handoff.md`, kiểm tra link/task records, commit & push `origin/main` | Toàn bộ test xanh, APK mới xuất chuẩn, push `origin/main` thành công | [x] |
