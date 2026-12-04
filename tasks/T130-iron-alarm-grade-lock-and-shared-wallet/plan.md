# Kế hoạch thực hiện — T130 (Chặng 1)

## Điểm bắt đầu

- Đã hoàn tất phỏng vấn `/grill-me` 6 câu với người dùng và đọc kỹ `mindclock-android-native/SKILL.md`, `AlarmRingService.kt`, `AlarmFireReceiver.kt`, `v1.py`, `subject_memory_service.py`.

## Các bước nhỏ

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Khởi tạo hồ sơ `T130` (`README.md`, `spec.md`, `plan.md`, `tests.md`, `worklog.md`, `handoff.md`), cập nhật `T129` handoff và đồng bộ quy tắc Kỷ luật thép vào `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/02-bao-thuc-android.md` | `check_task_records.py` & `check_docs_links.py` PASS | [x] |
| 2 | Nâng cấp Android Kotlin (`AlarmRingService.kt`, `AlarmFireReceiver.kt`, `AlarmSchedulerImpl.kt`, `MainActivity.kt`, `AlarmSchedulerService`): giữ FGS canh gác khi mở câu, bắt `onTaskRemoved` đặt `AlarmManager.setAlarmClock` nổ chuông lại sau `10s`, hạn làm bài `125s`, thêm method `armChallengeWatchdog` & `retriggerChallengeAlarm` | `:app:testDebugUnitTest` (`AlarmRingPrivacyAndStateTest`) PASS, không dùng `PendingIntent.getService` ngầm | [x] |
| 3 | Khóa cứng `gradeLevel` (`Lớp 10` / `Lớp 11` / `Lớp 12`) & chống lặp đề khi `Đổi câu`: sửa `subject_memory_service.py`, `GET /v1/challenges/next` (`grade`, `exclude_ids`), `MindClockShellScreen._hydrateRemoteProfileAndTimetable` và `SoloTrainingQuestionBank` + `CafeSubjectQuizService` | Hồ sơ `Lớp 12` 100% nhận đề `Lớp 12` (online & offline) | [x] |
| 4 | Xây dựng Ví chung Server-Authoritative (`UserWallet`, `WalletLedger`, `/v1/wallet/*`, cộng `+30 Xu` / `+5 Sao` khi xong chuông sáng, trần `max 1 Vé Phá Chuông`) và đồng bộ `CafeEconomyState` + `GuestWorkspaceViewModel` + Godot host payload | `pytest` ví chung, trần 1 vé & idempotency PASS | [x] |
| 5 | Nâng cấp `MorningQuestionPopupModal` (`02:00` đếm ngược trực tiếp, nút `Đổi câu khác (2/2)`, nút `Dùng Vé Phá Chuông` / `Phá chuông -100 Xu`, 0 Skip miễn phí) và dải Ví/Mua Vé trên `TodayScreen` | Widget tests `T130` & `320dp/200%` PASS | [x] |
| 6 | Chạy toàn bộ cổng kiểm thử (`pytest`, `:app:testDebugUnitTest`, `flutter analyze`, `flutter test`), chạy `check_docs_links.py` & `check_task_records.py`, commit & push `T129 + T130` lên `origin/main` | Tất cả test xanh, commit lên `origin/main` | [x] |

## Rủi ro và đường lui

- **Android 12–15 chặn mở Service từ nền:** Tuyệt đối dùng `AlarmManager.setAlarmClock` trỏ vào `BroadcastReceiver` (`AlarmFireReceiver`) để được Android cấp miễn trừ FGS (`ALARM_MANAGER` exemption) hợp lệ 100% ngay cả khi người dùng vừa vuốt kill app.
- **Mất mạng lúc chuông sáng reo:** `CafeEconomyState` lưu local số `Vé Phá Chuông` (`0..1`) và số `Xu` đã đồng bộ gần nhất, cho phép dùng vé/trừ `100 Xu` ngay trên máy để tắt chuông rồi đồng bộ bù lên `/v1/wallet` khi có mạng.
