# T110 — Pipeline iOS TestFlight & Duy trì Phát hành Android APK

- **Trạng thái:** `verifying`
- **Mục tiêu:** Chuẩn bị đầy đủ cấu hình để đưa bản iOS lên **Apple TestFlight** qua GitHub Actions `macos-latest` (đồng bộ Bundle ID `com.mindclock.app`, `ITSAppUsesNonExemptEncryption=false`, `app/ios/ExportOptions.plist`, `.github/workflows/ios-testflight.yml`), giữ **Android phát hành qua `.apk` trực tiếp** (`.github/workflows/android-release-apk.yml`), và cập nhật đúng thông tin phát hành lên Web Portal & trang `/download`.
- **Nguồn yêu cầu:** Yêu cầu người dùng (04/12/2026): chạy iOS trên TestFlight và Android vẫn dùng APK trước, sau này update dần.
- **Chủ sở hữu/reviewer:** MindClock Team
- **Phạm vi file dự kiến:**
  - `app/ios/Runner/Info.plist`, `app/ios/ExportOptions.plist`, `app/ios/Runner.xcodeproj/project.pbxproj`
  - `.github/workflows/ios-testflight.yml`
  - `docs/download/index.html`, `services/api/app/web/index.html`, `docs/00-start/01-hien-trang.md`
  - `app/test/t110_ios_testflight_config_test.dart`
- **Liên quan:** `T109`.
- **Source refs đã đọc:** `.github/workflows/android-release-apk.yml`, `.github/workflows/ci.yml`, `app/android/app/build.gradle.kts`, `app/ios/Runner/Info.plist`, `app/ios/Runner.xcodeproj/project.pbxproj`, `docs/05-future/01-ios.md`.
- **Điểm tiếp tục:** Cập nhật Bundle ID `com.mindclock.app`, tạo `ExportOptions.plist`, viết `.github/workflows/ios-testflight.yml`, thêm test kiểm tra cấu hình và push `origin/main`.

## Cổng trước coding

- [x] Đã đối chiếu Bundle ID Android (`com.mindclock.app`) với iOS Runner (`com.mindclock.mindclockApp`).
- [x] Đã kiểm tra `.github/workflows/android-release-apk.yml` (vẫn giữ luồng `mindclock-android.apk`).
- [x] `spec.md`, `plan.md`, `tests.md` đã điền đầy đủ.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt và ghi rõ phần phụ thuộc Apple Developer account / GitHub Secrets ngoài repo.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` ghi kết quả thực chạy.
- [ ] Đã chạy `check_docs_links.py`, `check_task_records.py`, `flutter test` & push `origin/main`.
