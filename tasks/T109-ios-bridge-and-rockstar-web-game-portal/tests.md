# Kế hoạch và kết quả kiểm thử T109

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Test `GET /`, `/play`, `/download` trên `app_env=production` & `development` kèm `/v1/auth/register` → `/v1/auth/login` → `/v1/study-rooms/public` | `200 OK`, `/demo` & `/product` vẫn `404` ở production, Auth token dùng chung app | `pytest -q tests/test_t109_web_portal_and_auth_sync.py tests/test_t088_release_gates.py` (Windows) | **PASS** (`04/12/2026`) |
| TC-02 | AC-02 | Request `/cafe-assets/maps/cafe-main.png`, `/cafe-audio/bgm/lofi_cafe_loop.wav` và traversal `..` | Asset hợp lệ `200 OK`, traversal trả `404` | `pytest -q tests/test_t109_web_portal_and_auth_sync.py` (Windows) | **PASS** (`04/12/2026`) |
| TC-03 | AC-03 | Kiểm tra HTML & JS controls (`cafe-canvas`, D-pad, `KeyW`/`ArrowUp`/`KeyE`/`ShiftLeft`/`KeyM`, sliders, Auth endpoints) | Đầy đủ control tương ứng, `viewport-fit=cover`, `prefers-reduced-motion` | `pytest -q tests/test_t109_web_portal_and_auth_sync.py` (Windows) | **PASS** (`04/12/2026`) |
| TC-04 | AC-04 | Kiểm tra `app/ios/` + `app.dart` `TargetPlatform.iOS` + full Flutter test suite | `2/2` test `T109` & `244/244` Flutter tests PASS, 0 analyze issues | `flutter analyze --no-pub && flutter test --no-pub -j 1` (Windows) | **PASS** (`244/244`, `04/12/2026`) |
| REG-01 | Chung | Rà docs links + task records + 6 nhóm `pytest` (`test_t109`, `test_t088`, `test_product_mobile`, `test_auth_jwt`, `test_api_v1`, `test_community_rooms_and_friends`) | `33 passed, 0 failed` | `services\api\.venv\Scripts\python.exe -m pytest -q ...` (Windows) | **PASS** (`33 passed`, `04/12/2026`) |
