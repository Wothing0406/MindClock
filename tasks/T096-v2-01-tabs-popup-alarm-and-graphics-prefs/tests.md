# Kế hoạch và kết quả kiểm thử T096 — V2-01

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Render `MindClockShellScreen` đã hoàn tất onboarding | Chỉ thấy `nav-today`, `nav-cafe`, `nav-me`; không thấy `nav-practice`, `nav-arena`; tab `Quán Cafe` mở `CafeHubScreen` | `cd app; flutter test --no-pub -j 1` (Windows 11) | PASS (2026-12-03, trong `204/204` passed) |
| TC-02 | AC-02 | Chuông thử thách reo → tap `Mở câu hỏi`; và kịch bản khởi động lại với `activeOpenOccurrenceToday != null` | Ở lại `Hôm nay` (index 0), hiển thị duy nhất 1 Popup câu hỏi (`morning-question-popup-dialog`), ẩn bộ chọn độ khó/tự luyện, có `Dừng khẩn cấp` hoạt động | `cd app; flutter test --no-pub -j 1` (Windows 11) | PASS (2026-12-03, trong `204/204` passed) |
| TC-03 | AC-03 | Trả lời sai 1..5 lần, thử `uncertain`, rồi trả lời đúng trong Popup | Lần sai 1–2 không có hint/`Bỏ cuộc`; sai lần 3 hiện `popup-method-hint`; sai lần 5 mới hiện `popup-abandon-session`; `uncertain` giữ nguyên count; đúng đóng popup và hiện banner chúc mừng | `cd app; flutter test --no-pub -j 1` (Windows 11) | PASS (2026-12-03, trong `204/204` passed) |
| TC-04 | AC-04 | Mở tab `Tôi` → đổi `Thấp/Cao`, `30 FPS`, `Giảm chuyển động`, `Gia Huy` → khởi tạo lại `GuestWorkspaceViewModel` từ cùng `SharedPreferences` | Giá trị mới lưu bền vững và đọc lại khớp 100% | `cd app; flutter test --no-pub -j 1` (Windows 11) | PASS (2026-12-03, trong `204/204` passed) |
| TC-05 | AC-05 | Pump ở chiều rộng `320dp` + `textScaleFactor 1.3`, rà `app/pubspec.yaml` & `MindClockAvatarCatalog`, chạy `flutter analyze` & toàn bộ `flutter test` | Không lỗi overflow/render, không còn `assets/game/` trong `pubspec.yaml`, 0 lỗi analyze, toàn bộ test pass | `cd app; flutter analyze --no-pub; flutter test --no-pub -j 1` (Windows 11) | PASS (2026-12-03: `No issues found!`, **204/204 passed**) |

## Cổng theo rủi ro

- Báo thức: giữ nguyên `EmergencyStop`, khôi phục câu hỏi qua restart, không tự động tắt/bỏ qua occurrence khi chưa trả lời đúng/bỏ cuộc/dừng khẩn cấp. **Test trên 2 máy Android vật lý chưa chạy trong lượt này** (cần build APK ở bước release).
- UI: tiếng Việt `vi-VN`, chữ ngắn rõ, không emoji hệ thống, responsive `320dp`, `textScaleFactor 1.3`.
- Backend (`services/api/`): không thay đổi nên không cần chạy lại `pytest` trong lượt này.
