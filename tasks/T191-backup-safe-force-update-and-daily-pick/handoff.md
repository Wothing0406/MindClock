# Bàn giao — T191

- **Trạng thái cuối:** `done` (đã deploy live lên VPS Production `100.127.204.9`).
- **Commit code:** `e2390ae` trên `origin/main`.
- **Live VPS verification:**
  - `/v1/app-version` & `/api/v1/app-version`: `webBuildId: "2026.12.19-t191"`, `minWebBuildId: "2026.12.19-t191"`, `forceWebUpdate: true`, `backupRequiredBeforeUpdate: true`, `androidVersionCode: 2`, `minAndroidVersionCode: 2`.
  - `/sw.js`: `mindclock-ios-shell-v16`.
  - `/v1/schedule/daily-pick` & `/v1/groups/test/daily-subject`: `401` (auth-guarded).
- **Quy tắc an toàn cho bản Android cũ:** Chưa nâng `minAndroidVersionCode` lên `3` vì file `dist/apk/mindclock-android.apk` vẫn là bản `0.2.0+2` (10/12/2026). Chỉ nâng `minAndroidVersionCode: 3` SAU KHI hoàn tất Flutter parity `T185`–`T191`, build APK `0.3.0+3` và upload thật lên VPS.
