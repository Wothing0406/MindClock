# Spec T148 — Tự tắt sau 15 phút reo liên tục (tăng dần âm lượng) & bỏ Dừng khẩn cấp ở Báo thức Sáng Chính

## Quyết định kiến trúc (cập nhật theo yêu cầu Long 2026-12-05)
1. **Báo thức Sáng Chính (`mode = challenge`):** Không có nút `Dừng khẩn cấp` miễn phí trên màn khóa (`AlarmRingActivity`) hay màn chuông Flutter (`AlarmRingScreen`). Người học bấm `Mở câu hỏi` để giải bài giữ Chuỗi (hoặc dùng `1 Vé Phá Chuông` / `-100 Xu` trong popup).
2. **Tăng dần âm lượng (`CRESCENDO_DURATION_MS = 60_000L`):** `AlarmRingService` khởi đầu ở mức `0.20f` (`20%`) và tăng dần mỗi `2s` lên `1.00f` (`100%`) trong `60s` đầu (`computeCrescendoGain`).
3. **Giới hạn reo/rung liên tục 15 phút (`MAX_CONTINUOUS_RING_MS = 900_000L`):** Ở tầng native (`AlarmRingService`), mỗi lượt chuông bắt đầu reo (`ACTION_START_RING`) sẽ đặt bộ đếm 15 phút cục bộ (offline, không cần Flutter). Nếu hết 15 phút mà người dùng không mở câu hỏi hoặc không hoàn thành, service tự động dừng âm/rung, hủy notification, đóng `AlarmRingActivity`, và ghi nhận sự kiện local `auto_timeout_15m` (`0 Chuỗi · 0 EXP`).
4. **Báo thức Phụ (`mode = normal`):** Giữ nguyên tắt 1 chạm (`Tắt chuông`) và `Hoãn 5 phút` bình thường, đồng thời cũng áp dụng tăng dần âm lượng + trần 15 phút tự tắt nếu không có tương tác.
5. **Dọn copy UI:** Loại bỏ toàn bộ chuỗi nhắc `Dừng khẩn cấp` trên màn khóa, hint phím cứng/Back, `app_strings.dart`, và `practice_session_screen.dart`.

## Acceptance Criteria
- **AC-T148-01:** `AlarmRingService` định nghĩa `MAX_CONTINUOUS_RING_MS = 900_000L`, `CRESCENDO_DURATION_MS = 60_000L`, `ACTION_AUTO_TIMEOUT`, `computeCrescendoGain`, `shouldAutoStopAfter`, và tự hủy timer khi chuyển sang `ACTION_STOP_SOUND_FOR_QUESTION` hoặc `ACTION_EMERGENCY_STOP` hoặc `onDestroy`.
- **AC-T148-02:** `AlarmRingActivity` ở `challenge` mode ẩn hoàn toàn `btnEmergencyStop` và mọi hint phím cứng/Back đều hướng dẫn bấm `Mở câu hỏi` + thông báo chuông tự tắt sau 15 phút (không nhắc `Dừng khẩn cấp`).
- **AC-T148-03:** `app_strings.dart`, `AlarmRingScreen`, `practice_session_screen.dart` không còn text quảng bá `Dừng khẩn cấp` ở mode thử thách.
- **AC-T148-04:** Tài liệu canonical (`AGENTS.md`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/02-bao-thuc-android.md`, `docs/00-start/01-hien-trang.md`) được cập nhật khớp hành vi mới và pass `check_docs_links.py`, `check_task_records.py`, Kotlin unit tests, Flutter tests, `flutter analyze`, APK release build.
