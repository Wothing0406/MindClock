# Spec T126 — Google Login, Web Onboarding, Chuông Màn Khóa, Game 2D Mobile 16:9 & Tách Profile / Menu Cài đặt

## Acceptance Criteria

- **AC1 (Web Google Login & 3-Step Onboarding Setup):**
  - `/v1/auth/register` và `/v1/auth/google` trả về `isNewUser` (`true` khi tạo user mới).
  - Web (`?v=t126`) preload `/v1/auth/providers` ngay khi mở trang, hiển thị nút Google GSI + thông báo fallback rõ khi trình duyệt chặn One-Tap.
  - Sau khi đăng ký mới hoặc đăng nhập Google mới trên Web, tự mở Wizard 3 bước `#onboarding-dialog` (Biệt danh + Khối lớp + Nhân vật -> Chọn nhiều môn THPT + Mục tiêu + Giờ dậy -> Xác nhận & `PATCH /v1/me`), mở lại được qua `#btn-open-onboarding`.

- **AC2 (Android Google Sign-In Native Bridge, App Auth & Vào Nhanh Không Chặn):**
  - `MainActivity.kt` đăng ký `MethodChannel("com.mindclock.app/google_auth")` nối `GoogleAuthBridgeHandler` dùng Android Credential Manager (`GetGoogleIdOption` / `GetSignInWithGoogleOption`).
  - `PersonalFlowViewModel.signInWithGoogle` tự đọc `serverClientId` từ `--dart-define` hoặc `fetchGoogleWebClientId()` (`GET /v1/auth/providers`).
  - `AccountAuthCard` có nút `Tiếp tục với Google` (`account-card-google-btn`); `WelcomeScreen` & `AuthScreen` có nút 1 chạm vào thẳng App không ép đăng nhập lại.

- **AC3 (Android Lock-screen Alarm Volume & Hard-Key Safeguards):**
  - `AlarmRingService` nâng `AudioManager.STREAM_ALARM` lên tối thiểu `70%` `maxVolume` (`computeMinimumSafeAlarmVolume`), giữ `AudioFocusRequest` (`USAGE_ALARM`) và khôi phục âm lượng cũ khi dừng chuông.
  - `AlarmRingActivity` chặn phím cứng `VOLUME_DOWN / VOLUME_UP / VOLUME_MUTE / BACK` khi đang reo ở màn khóa; nút `Dừng khẩn cấp` 1 chạm vẫn dừng chuông ngay lập tức theo `AGENTS.md §3`.

- **AC4 (Giao diện Sáng ấm, Sửa Đấu trường, Game 2D Màn Ngang 16:9 & Tách Profile / Menu Cài đặt):**
  - `MaterialApp` mặc định `ThemeMode.light` (`darkThemeEnabled: false`); có nút chuyển Sáng ấm / Chế độ tối trong Cài đặt; ẩn lỗi tiếng Anh Cloudflare thô.
  - `ArenaScreen` bọc trong `Scaffold` (không còn gạch chân vàng kép) và `CombatCatalog` dùng sprite/map `assets/cafe_v2/...` thật (không xóa bất kỳ asset nào).
  - `CafeHubScreen` + `CafeLandscapeGameScreen` + `CafePlayableStageCard` chạy thế giới Game 2D RPG đồng bộ Web (HUD Gỗ-Đồng, xoay ngang 16:9 toàn màn hình, Menu Order Barista, Ngồi bàn + ly nước + FX, Follow-Cam, NPC tuần tra, Đấu Boss 10 môn trên sân với vòng cảnh báo đỏ & khung vượt ải 1–3 sao).
  - `MeGuestScreen` thiết kế chuẩn Facebook Profile học sinh (Ảnh bìa + Avatar tròn đè mép + 2 nút ngang + tab con + `Xem nhanh` gọn sạch) tách rời hoàn toàn khỏi `AppSettingsScreen` (`Menu & Cài đặt` dạng gập/mở).

- **AC5 (Verification & Product Build):**
  - Đạt `node --check`, `pytest`, Gradle `:app:testDebugUnitTest`, `flutter analyze --no-pub`, `flutter test --no-pub` (không tràn ở `320dp` / `200%`), `check_docs_links.py`, `check_task_records.py`, và đóng gói lại `app-release.apk`.
