# Kế hoạch thực hiện T110

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Tạo hồ sơ `tasks/T110-ios-testflight-and-android-apk-pipeline/` | Đủ 6 file mẫu đúng chuẩn | [x] |
| 2 | Đồng bộ Bundle ID `com.mindclock.app` trong `project.pbxproj`, thêm `ITSAppUsesNonExemptEncryption=false` vào `Info.plist`, tạo `app/ios/ExportOptions.plist` | `plistlib.load` & `TC-01` PASS | [x] |
| 3 | Tạo `.github/workflows/ios-testflight.yml` (`macos-latest` + TestFlight `xcrun altool` + `--no-codesign` fallback) và cập nhật copy `/download` & `web/index.html` | `yaml.safe_load` & `TC-02` PASS | [x] |
| 4 | Viết `app/test/t110_ios_testflight_config_test.dart`, chạy `pytest`, `flutter analyze`, `flutter test`, `check_docs_links.py`, `check_task_records.py` | Toàn bộ PASS | [x] |
| 5 | Cập nhật `docs/00-start/01-hien-trang.md`, `handoff.md`, commit & push `origin/main` | SHA khớp `origin/main` (`3464718`) | [x] |
