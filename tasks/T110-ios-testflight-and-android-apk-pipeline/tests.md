# Kế hoạch và kết quả kiểm thử T110

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Đọc & kiểm tra `project.pbxproj`, `Info.plist`, `ExportOptions.plist` | Bundle ID `com.mindclock.app`, `ITSAppUsesNonExemptEncryption`, `app-store-connect` | `plistlib.load` & `flutter test --no-pub test/t109_ios_platform_wiring_test.dart test/t110_ios_testflight_config_test.dart` | **PASS** (`4/4`, `04/12/2026`) |
| TC-02 | AC-02 | Parse YAML & đối chiếu nội dung `.github/workflows/ios-testflight.yml` và `android-release-apk.yml` | Không lỗi cú pháp YAML, đủ bước `flutter build ipa` + `xcrun altool` + fallback `--no-codesign` | `yaml.safe_load` (`YAML_PLIST_OK`) & `flutter test` | **PASS** (`04/12/2026`) |
| TC-03 | AC-03 | Chạy `pytest` cho Web Portal & `/download` | `200 OK`, có thông tin Android APK + iOS TestFlight | `pytest -q tests/test_t109_web_portal_and_auth_sync.py tests/test_t088_release_gates.py` | **PASS** (`3 passed`, `04/12/2026`) |
