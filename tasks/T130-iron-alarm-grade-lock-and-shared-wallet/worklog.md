# Nhật ký làm việc — T130

## 04/12/2026 — Chốt thiết kế `/grill-me` & Khởi tạo Chặng 1 (`T130`)

- Hoàn thành phỏng vấn 6 câu `/grill-me` với người dùng, chốt kiến trúc tổng thể 3 chặng (`T130` → `T131` → `T132`) không VIP, không Ads.
- Xác định chính xác 2 nguyên nhân kỹ thuật từ ảnh chụp điện thoại của người dùng:
  1. `AlarmRingService.handleStopSoundForQuestion` gọi `stopSelf()` và đặt hẹn giờ qua `PendingIntent.getService` nên khi vuốt tắt app trên Android 12+, hệ điều hành chặn khởi chạy ngầm -> đổi sang giữ FGS canh gác + bắt `onTaskRemoved` đặt `AlarmManager.setAlarmClock` -> `AlarmFireReceiver` nổ chuông lại sau `10s`.
  2. `User.grade_band` mặc định `'Lớp 11'`, `RemotePersonalFlowRepository.fetchNextChallenge` không gửi `grade`, và `_MORNING_MCQ_BANK` trộn câu `cấp số cộng` của `Lớp 11` cho mọi khối -> tách ngân hàng theo khối lớp và truyền/đồng bộ `grade` xuyên suốt.


## 04/12/2026 — Hoàn thành Chặng 1 (`T130`): Watchdog 10s, Khóa Lớp 10–12 & Ví chung Xu/Sao

- Sửa thêm lỗi tinh vi ở `AlarmSchedulerImpl.consumePendingRingLaunch()` (vốn xóa `activeRingPayload` khi `ringState == STATE_SOUND_STOPPED_REVIEW_ACTIVE`) và lỗi cũ ở `GuestWorkspaceViewModel.markAlarmOccurrenceSkipped()` (vốn cộng nhầm Xu dậy đúng giờ khi skip).
- Bổ sung bảng `user_wallets`, `wallet_ledgers`, migration `0013_shared_wallet_and_break_tickets.py`, các route `/v1/wallet`, `/v1/wallet/earn`, `/v1/wallet/buy-item`, `/v1/wallet/use-break-ticket` (chặn `409 BREAK_TICKET_CAP_REACHED` khi mua quá `1/1` vé).
- Bổ sung 3 câu Toán `Lớp 10` GDPT 2018 vào `CafeSubjectQuizService` để toàn bộ khối `Lớp 10/11/12` đều khớp 100% khối lớp.
- Xác minh xanh toàn bộ: `pytest` (`test_t130_iron_alarm_grade_and_wallet.py` — `2 passed`), `:app:testDebugUnitTest` (`AlarmRingPrivacyAndStateTest` — `BUILD SUCCESSFUL`), `flutter analyze --no-pub` (`No issues found!`), và widget tests `T130`.
