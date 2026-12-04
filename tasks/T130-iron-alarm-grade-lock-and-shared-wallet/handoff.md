# Bàn giao nhiệm vụ — T130

- **Trạng thái cuối:** `done`
- **Đã làm:**
  1. Nâng cấp Android native (`AlarmRingService.kt`, `AlarmFireReceiver.kt`, `AlarmSchedulerImpl.kt`, `MainActivity.kt`) giữ FGS canh gác khi mở câu hỏi, bắt `onTaskRemoved`/`onDestroy` hẹn `AlarmManager.setAlarmClock` nổ chuông lại sau `10s` và hạn làm bài `02:00` (`120s`).
  2. Khóa cứng `gradeLevel` (`Lớp 10`/`Lớp 11`/`Lớp 12`) trên cả `GET /v1/challenges/next`, đồng bộ hồ sơ và ngân hàng câu hỏi offline (`SoloTrainingQuestionBank`, `CafeSubjectQuizService`), chặn ghi đè `'Lớp 12'` bằng mặc định `'Lớp 11'`.
  3. Bỏ Skip miễn phí trên `MorningQuestionPopupModal`; thêm đếm ngược `02:00`, `Đổi câu khác` cùng lớp tối đa `2/2` lần không lặp đề, và cơ chế `Dùng Vé Phá Chuông (1/1)` / `Phá chuông (-100 Xu)` (`0 Chuỗi · 0 EXP`).
  4. Xây dựng Ví chung Server-Authoritative (`user_wallets`, `wallet_ledgers`, `/v1/wallet/*`) thưởng `+30 Xu` (và `+5 Sao` mốc Chuỗi 7 ngày), chặn tuyệt đối giữ quá `1/1` `Vé Phá Chuông`.
- **File/code/docs thay đổi:** `app/android/app/src/main/{AndroidManifest.xml,kotlin/com/mindclock/app/*}`, `services/api/app/{db/models.py,services/wallet_service.py,services/subject_memory_service.py,routes/v1.py,schemas.py}`, `services/api/alembic/versions/0013_shared_wallet_and_break_tickets.py`, `app/lib/**`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/02-bao-thuc-android.md`.
- **Test đã chạy (04/12/2026 — Windows 11):**
  - `pytest services/api/tests/test_t130_iron_alarm_grade_and_wallet.py`: `2 passed`
  - `gradlew :app:testDebugUnitTest --tests com.mindclock.app.AlarmRingPrivacyAndStateTest`: `BUILD SUCCESSFUL`
  - `flutter analyze --no-pub`: `No issues found!`
  - `flutter test --no-pub` (`t130`, `t129`, `t096`, `t100`, `backend_integration_contract_test`, `study_focus_local_test`): toàn bộ PASS
- **Test chưa chạy/giới hạn:** Kiểm chứng vật lý trên điện thoại Android OEM (Xiaomi/Samsung) đối với `onTaskRemoved` + `setAlarmClock` `10s`.
- **Rủi ro còn lại:** Chế độ tiết kiệm pin cực đoan của một số ROM Android tùy biến cần cấp quyền AutoStart/Unrestricted Battery trên máy thật.
- **Điểm tiếp tục chính xác:** Chuyển sang **Chặng 2 (`T131`)**: Sảnh Chờ Godot (`Popup Chọn Nhân vật` + `Chọn Kênh Quán`), WebSocket World Channel Sharding, Bong bóng Chat trên đầu nhân vật, Kết bạn và Quyền Mic Android (`RECORD_AUDIO`) theo bàn học.
- **Git:** Nhánh `main` (commit kèm `T129 + T130` và push `origin/main`).
- **Quyết định phải xin người phụ trách:** Không còn.
