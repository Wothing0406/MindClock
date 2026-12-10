# Tests — T173

| AC | Test Case | File kiểm thử | Kết quả |
| --- | --- | --- | --- |
| AC1 | Nginx dynamic upstream resolver & APK direct serving (`200`, `application/vnd.android.package-archive`, không bị `sw.js` chặn) | `apps/ios-pwa/src/__tests__/t173ProductionReliability.test.tsx` & Live VPS smoke test | **PASSED** (`sw.js` `v13` + VPS verify) |
| AC2 | Static `/manifest.webmanifest` & `/apple-touch-icon.png?v=173` (`180x180` RGB PNG) | `apps/ios-pwa/src/__tests__/t173ProductionReliability.test.tsx` | **PASSED** (`21/21` Vitest) |
| AC3 | `.ics` chứa `BEGIN:VTIMEZONE` (`Asia/Ho_Chi_Minh`), `DTSTAMP`, `VALARM` và trả `200 text/calendar` cả khi có và không có token + xuất `.ics` phía client | `apps/ios-pwa/src/__tests__/t173ProductionReliability.test.tsx` & `ios_web_api` Python check | **PASSED** (`IOS_WEB_API_ICS_OK`) |
| AC4 | `SettingsModal` mở hướng dẫn khi `hub == null`, không tải `.shortcut` chưa ký, mọi nút bấm `<= 4` từ | `apps/ios-pwa/src/__tests__/t173ProductionReliability.test.tsx` | **PASSED** (`tsc -b && vite build` 0 errors) |
