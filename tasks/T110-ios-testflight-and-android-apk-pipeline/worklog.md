# Nhật ký thực hiện và vòng sửa T110

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-04 | Đồng bộ `com.mindclock.app`, tạo `ExportOptions.plist`, viết `.github/workflows/ios-testflight.yml`, cập nhật `/download` & `web/index.html` | Cần chạy iOS TestFlight qua GitHub Actions `macos-latest` vì máy dev dùng Windows, đồng thời giữ Android APK trực tiếp để phát hành & update dần | Tạo cấu hình TestFlight + test `t110_ios_testflight_config_test.dart` | `YAML_PLIST_OK`, `pytest` (`3 passed`), `flutter analyze` (`0 issues`), `t109+t110` (`4/4` PASS) | Push `origin/main` và bàn giao hướng dẫn chạy TestFlight + Android APK |
