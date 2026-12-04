# Đặc tả nhiệm vụ — T130 (Chặng 1)

## Bối cảnh & Quyết định kiến trúc từ `/grill-me`

Người dùng kiểm thử trực tiếp trên điện thoại và chốt thiết kế qua `/grill-me` (04/12/2026):
1. Vuốt tắt app sau khi bấm `Mở câu hỏi` hiện làm tắt luôn chuông vì `AlarmRingService` gọi `stopSelf()` và dùng `PendingIntent.getService` (bị Android 12+ chặn khi app ở nền). Quyết định: **Chế độ Kỷ luật thép (`02:00` đếm ngược; vuốt tắt app chuông nổ lại sau `10s` qua `AlarmManager.setAlarmClock` + `AlarmFireReceiver`)**.
2. Hồ sơ chọn `Lớp 12` nhưng nhận câu `Lớp 11` (`cấp số cộng`) do client chưa truyền `gradeLevel` lên `/v1/challenges/next` và server fallback sang `Lớp 11`. Quyết định: **Khóa cứng đúng khối lớp (`Lớp 10` / `Lớp 11` / `Lớp 12`) trên cả API, DB seed và kho câu offline**.
3. Quyết định kinh tế học sinh: **Không VIP, Không Ads**. Dùng **Ví chung `Xu` + `Sao`** giữa App và Game: giải đúng Báo thức Sáng Chính `+30 Xu` (`+5 Sao` ở mốc chuỗi chia hết cho 7), Đốt giờ `+15..40 Xu`, Boss `+25 Xu`; mua **`Vé Phá Chuông` (`100 Xu` / `2 Sao`, tối đa giữ `1/1` vé trong túi)** và **`Khiên Giữ Chuỗi` (`150 Xu` / `3 Sao`)**. Không có Skip miễn phí — bí đề được **`Đổi câu khác cùng lớp` tối đa `2` lần**, hoặc tiêu `1 Vé Phá Chuông` / `100 Xu` để tắt chuông (`0 Streak`).

## Tiêu chí nghiệm thu (Acceptance Criteria)

- **AC-01 (Chống tắt app lậu `10s` & Hạn làm bài `02:00`):**
  - Khi bấm `Mở câu hỏi` trên chuông `challenge`, `AlarmRingService` dừng phát nhạc/rung nhưng giữ Foreground Service canh gác (`START_STICKY`) và đặt `AlarmManager.setAlarmClock` -> `AlarmFireReceiver` (`ACTION_RERING_IF_UNSOLVED`) ở mốc `125s`.
  - Nếu người dùng vuốt đóng app khỏi Recents (`AlarmRingService.onTaskRemoved`), hệ thống lập tức đặt `AlarmManager.setAlarmClock` nổ chuông lại sau **`10 giây`**.
  - Trên Flutter `MorningQuestionPopupModal`, đồng hồ đếm ngược **`02:00`** chạy trực tiếp; chạm `00:00` chưa giải xong sẽ gọi native `retriggerActiveChallengeAlarm` cho chuông reo lớn trở lại.
- **AC-02 (Khóa cứng đúng Khối Lớp `Lớp 10` / `Lớp 11` / `Lớp 12`):**
  - `RemotePersonalFlowRepository.fetchNextChallenge` gửi tham số `grade` (`Lớp 10`/`Lớp 11`/`Lớp 12`) và `excludeIds` lên `GET /v1/challenges/next`.
  - Backend `/v1/challenges/next`, `seed.py`, `subject_memory_service.py` và Flutter `SoloTrainingQuestionBank` phân tách câu hỏi chuẩn GDPT 2018 theo đúng từng khối lớp; khi hồ sơ là `Lớp 12`, 100% câu trả về (cả online lẫn offline) có `gradeBand == 'Lớp 12'`, không bao giờ lọt câu `cấp số cộng` của `Lớp 11`.
- **AC-03 (Đổi đề `2/2` lần & Phá chuông bằng Vé / `100 Xu`, 0 Skip miễn phí):**
  - Popup câu hỏi sáng không có nút Skip miễn phí hay `Dừng khẩn cấp` miễn phí.
  - Có nút **`Đổi câu khác (còn 2/2)`** nạp đề mới cùng môn & cùng khối lớp (không lặp đề vừa hiện) và đặt lại đồng hồ `02:00`.
  - Chỉ cho tắt chuông không giải khi người dùng bấm **`Dùng Vé Phá Chuông (1 vé)`** (nếu túi có vé) hoặc **`Phá chuông (-100 Xu · 0 Chuỗi)`** (nếu ví `>= 100 Xu`); sau khi dùng, chuông tắt hẳn, `0 Streak · 0 EXP` cho sáng đó.
- **AC-04 (Ví Chung `Xu` + `Sao` & Trần tồn kho `1/1 Vé Phá Chuông`):**
  - Backend cung cấp `GET /v1/wallet`, `POST /v1/wallet/buy-item`, `POST /v1/wallet/use-break-ticket`, `POST /v1/wallet/earn` (idempotent, transaction an toàn); giải đúng phiên báo thức sáng cộng `+30 Xu` (và `+5 Sao` khi `streak % 7 == 0`).
  - Mua `Vé Phá Chuông` khi `breakTickets >= 1` bị chặn với mã `BREAK_TICKET_CAP_REACHED` (`409`) trên cả server và local wallet.
  - Tab `Báo thức` hiển thị gọn số dư **`Xu` · `Sao` · `Vé Phá Chuông (0/1)`** kèm nút mua nhanh bằng `Xu` cày được.
