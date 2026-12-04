# Kế hoạch và kết quả kiểm thử — T130

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Mở câu hỏi chuông Sáng Chính: kiểm tra đồng hồ đếm ngược `02:00`, hết `02:00` gọi `retriggerChallengeAlarm` reo lại chuông; kiểm tra `onTaskRemoved` -> `setAlarmClock` `10_000ms` -> `AlarmFireReceiver` & `consumePendingRingLaunch` giữ payload `STATE_SOUND_STOPPED_REVIEW_ACTIVE` | Chuông reo lại khi hết `02:00` hoặc vuốt tắt app sau `10s`; không có nút dừng miễn phí | `gradlew :app:testDebugUnitTest` + `flutter test` (`t130_iron_alarm_grade_and_wallet_test.dart`) | **PASS** (04/12/2026, Windows 11, JDK 21, Flutter 3.x) |
| TC-02 | AC-02 | Thiết lập hồ sơ `Lớp 12` (môn `TOAN`), gọi `GET /v1/challenges/next?subject=TOAN&grade=Lớp 12` 8 lần liên tiếp kèm `exclude_ids` và test cả luồng offline fallback (`Lớp 10/11/12`) | 100% câu hỏi trả về khớp đúng khối lớp (`Lớp 12` Đạo hàm/Tích phân/Oxyz/Bayes, `0` câu `cấp số cộng` `Lớp 11`) | `pytest` (`test_t130_iron_alarm_grade_and_wallet.py`) + `flutter test` (`t100`, `t130`) | **PASS** (04/12/2026, Python 3.12 / Flutter) |
| TC-03 | AC-03 | Trên Popup câu hỏi sáng: kiểm tra không có Skip miễn phí (kể cả sau 5 lần sai ở `t096`); bấm `Đổi câu khác` 2 lần ra đề mới cùng lớp và khóa nút ở `0/2`; phá chuông bằng `1 Vé Phá Chuông` tắt chuông thành công với `0 Streak · 0 EXP` | Đổi tối đa 2 lần, phá chuông trừ đúng 1 vé và không cộng Streak/Xu | `flutter test` (`t096`, `t130`) | **PASS** (04/12/2026) |
| TC-04 | AC-04 | Kiểm tra API `/v1/wallet/*` & Local Wallet: giải đúng Báo thức Chính nhận `+30 Xu`; mua `Vé Phá Chuông` lần 1 (`-100 Xu`, `breakTickets=1`), mua tiếp lần 2 khi chưa dùng bị từ chối `409 BREAK_TICKET_CAP_REACHED` | Ví cộng/trừ chính xác, idempotent, chặn tuyệt đối giữ quá 1 `Vé Phá Chuông` | `pytest` (`test_t130_iron_alarm_grade_and_wallet.py`) + `flutter test` (`t130`) | **PASS** (04/12/2026) |
| TC-05 | AC-01..04 | Chạy regression (`flutter analyze --no-pub`, `t096`, `t100`, `t129`, `t130`, `backend_integration_contract_test`, `study_focus_local_test`, `check_docs_links.py`, `check_task_records.py`) | `0` lỗi phân tích tĩnh, toàn bộ test xanh | PowerShell / Windows 11 | **PASS** (04/12/2026) |

## Cổng theo rủi ro

- Máy thật Android OEM (Xiaomi/Samsung/Oppo): cần kiểm tra vật lý hành vi `onTaskRemoved` + `setAlarmClock` `10s` khi bật chế độ tiết kiệm pin gắt của hãng (sẽ nghiệm thu trên APK xuất ở cuối đợt).
- Đồng bộ Ví offline -> online: dùng `idempotencyKey` cho mọi giao dịch mua/dùng vé để không trừ hai lần khi mạng chập chờn.
