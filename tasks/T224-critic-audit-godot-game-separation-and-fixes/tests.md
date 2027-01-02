# Tests — T224

| TC | Mô tả | Kết quả |
|---|---|---|
| TC-1 | `services/ios_web_api/tests/test_t224_ws_and_antibypass.py`: WS reject `4401` (not HTTP `403`), anti-bypass double-submit lock, rapid-guess `<1800ms` guard | PENDING |
| TC-2 | `sw.js`: mọi fallback trả `Response` hợp lệ (`mindclock-ios-shell-v24`) | PENDING |
| TC-3 | Godot headless test (`test_cafe_headless.gd`): `0 SCRIPT ERROR`, 0 `Elo` UI, TF4 `per_statement`, colliders `cafe-main` | PENDING |
| TC-4 | Web PWA: `tsc --noEmit`, `vitest run`, `npm run build` | PENDING |
| TC-5 | Android Flutter: `flutter analyze`, widget tests, build APK `0.5.1+8` | PENDING |
| TC-6 | Chrome CDP (`1280x800` & `390x844`): 0 console errors, 0 WS 403, 0 SW errors, mở thẳng Godot 2D trên `Game Cafe`, TF4 inline | PENDING |
| TC-7 | Live VPS `dell`: `/api/v1/app-version`, `/godot-cafe/index.html`, `/sw.js`, `/download/mindclock-android.apk`, WS probe | PENDING |
