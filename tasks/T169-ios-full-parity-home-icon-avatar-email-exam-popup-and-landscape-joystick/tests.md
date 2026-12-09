# Tests T169 (AC ↔ TC)

| AC | Test Case (TC) | Lệnh kiểm tra | Kết quả |
|---|---|---|---|
| AC1 | TC1: Kiểm tra tệp PNG `apple-touch-icon.png` (180x180), `icon-192.png`, `icon-512.png`, manifest `orientation: any` và nhận diện đúng iPhone/iPad/Android/Desktop | `pytest services/ios_web_api/tests` + `npx vitest run` | **PASS** (2026-12-09) |
| AC2 | TC2: Tải ảnh Avatar riêng & kế hoạch cá nhân hóa lưu lên PostgreSQL (`user_personalization`) và đồng bộ hai chiều App ↔ Web ↔ Nhóm | `pytest services/ios_web_api/tests` + `pytest services/api/tests` + `npx vitest run` | **PASS** (2026-12-09) |
| AC3 | TC3: Đăng ký tài khoản tự động kích hoạt gửi mã xác thực email 6 số và xác thực thành công trên cả Core API (`/v1`) & Web BFF (`/api/v1`), có UI xác thực trên cả App Android & Web | `pytest services/ios_web_api/tests` + `flutter analyze --no-pub` | **PASS** (2026-12-09) |
| AC4 | TC4: Báo thức iOS gợi ý giờ dậy theo lịch học (`computeTimetableWakeSuggestion`), hỗ trợ chuông một lần (`weekdays = []`), `AUTO` theo TKB hôm nay, âm sắc tăng dần, và bảo vệ `uncertain` không tăng lần sai khi rớt mạng | `pytest services/ios_web_api/tests` + `npx vitest run` | **PASS** (2026-12-09) |
| AC5 | TC5: Popup Tạo Đề sinh đủ 6/12/22/28 câu 3 phần theo khối lớp/chuyên đề + kiểm tra từng câu; hoàn thành FocusShift/Luyện đề cộng `study_care` cho Mầm Sáng; Nhóm giữ chuỗi mở thẳng vào chung kênh Phòng học & Quán Cafe | `pytest services/ios_web_api/tests` + `npx vitest run` | **PASS** (2026-12-09) |
| AC6 | TC6: Game iOS `aspect="keep"`, triệt tiêu ghi đè `joy_touch_idx` trên WebKit, xoay ngang toàn màn hình 90° CW & Joystick 360° khử góc xoay chính xác cả 4 hướng | `npx vitest run` + `python scripts/build_godot_cafe.py` (`GODOT_HEADLESS_TEST_PASS`) | **PASS** (2026-12-09) |
| AC7 | TC7: Hồ sơ tách gọn 3 tab (`Tiến độ`, `Danh hiệu`, `Bạn bè`) + `SettingsModal.tsx` độc lập, mọi nút hành động `<= 4` từ, 0 từ kỹ thuật cấm, build `tsc -b && vite build` sạch | `npx vitest run` + `npm run build` + `flutter analyze --no-pub` | **PASS** (2026-12-09) |
