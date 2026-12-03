# Đặc tả nhiệm vụ T110

## Vấn đề và kết quả mong muốn

Người dùng muốn thử nghiệm bản **iOS qua TestFlight** và vẫn phát hành **Android qua file APK** trước để update dần về sau, trong khi máy local là Windows chưa có Xcode.

Sau `T110`:
1. Android giữ nguyên workflow [android-release-apk.yml](../../.github/workflows/android-release-apk.yml) xuất `mindclock-android.apk` lên GitHub Releases & `/download/mindclock-android.apk`.
2. iOS thống nhất Bundle ID `com.mindclock.app`, có `ITSAppUsesNonExemptEncryption=false` (khai báo chuẩn HTTPS để không bị kẹt hàng chờ export compliance trên TestFlight), `app/ios/ExportOptions.plist`, và workflow `.github/workflows/ios-testflight.yml` chạy trên **`macos-latest`**:
   - Luôn build kiểm Swift/Xcode (`flutter build ios --release --no-codesign`) kể cả khi chưa nạp chứng chỉ Apple.
   - Tự động ký `.ipa` và đẩy lên **TestFlight** (`xcrun altool --upload-app`) ngay khi người dùng thêm 6 Apple Secrets vào GitHub Secrets.
3. Trang `/download` và `#download` trên Web Portal giải thích rõ Android cài APK trực tiếp & iOS chạy qua TestFlight (chỉ cần khi dùng Báo thức & To-do, còn game 2D chạy ngay trên Web PC).

## Phạm vi

- **Trong phạm vi:** Cấu hình iOS TestFlight (`Info.plist`, `ExportOptions.plist`, `project.pbxproj`), GitHub Actions `.github/workflows/ios-testflight.yml`, cập nhật copy Web Portal & `/download`, unit test cấu hình `T110`.
- **Ngoài phạm vi:** Không tự cấp Apple Developer Account hoặc tự sinh chứng chỉ `.p12` / `.mobileprovision` thay người dùng; không xuất `.ipa` trực tiếp trên máy Windows.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Kiểm tra `app/ios/Runner/Info.plist`, `project.pbxproj`, `ExportOptions.plist` | Bundle ID đồng nhất `com.mindclock.app`, có `ITSAppUsesNonExemptEncryption` = `false`, `ExportOptions.plist` dùng `app-store-connect` | TC-01 (`flutter test`) |
| AC-02 | Kiểm tra `.github/workflows/ios-testflight.yml` và `android-release-apk.yml` | YAML hợp lệ, có nhánh fallback `--no-codesign` khi chưa có Apple Secrets và nhánh ký `.ipa` + `xcrun altool` upload TestFlight khi đủ 6 secrets; workflow Android APK không bị hỏng | TC-02 (`flutter test` + YAML parse Python) |
| AC-03 | Kiểm tra Web Portal (`/`) và `/download` | Có thông tin TestFlight cho iOS + tải APK Android trực tiếp, giữ `test_t109` & `test_t088` pass | TC-03 (`pytest`) |
