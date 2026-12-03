# T117 — Loại bỏ Dev/Demo Clutter & Chuẩn hoá Ngôn ngữ Sản phẩm trên Web, Backend và App

- **Trạng thái:** `done`
- **Mục tiêu:** Biến MindClock Web từ cảm giác "bản demo test" thành sản phẩm chỉn chu:
  1. Gỡ bỏ toàn bộ nút/chỉ số debug của lập trình viên khỏi UI người dùng (`[B] Hitbox`, `Dọn Cache`, khối `Tối ưu tài nguyên Web`, tọa độ thô `Vị trí (212, 484)`, câu `"& dọn cache..."` trong loading).
  2. Thay toàn bộ câu chữ gượng/demo (`"Chơi thử ngay"`, `"Chế độ Khách Web"`, `"Email thật (không dùng email rác / 10 phút)"`, `"email rác"`) bằng ngôn ngữ sản phẩm tự nhiên, lịch sự (`"Vào Quán Cafe"`, `"Email"`, `"Vui lòng dùng địa chỉ email cá nhân đang hoạt động."`) trên Web, Backend và Flutter.
  3. Giữ nguyên tính năng bảo vệ chống email tạm/DNS MX ở backend & client và dọn cache tự động âm thầm khi chuyển phòng.
- **Nguồn yêu cầu:** Phản hồi trực tiếp của người dùng ngày `04/12/2026` (`/ponytail`).
- **Chủ sở hữu/reviewer:** AI Agent + Người phụ trách MindClock.
- **Phạm vi file dự kiến:** `services/api/app/web/{index.html,portal.js}`, `services/api/app/auth/local_auth.py`, `app/lib/domain/services/real_email_validator.dart`, `services/api/tests/test_t109_web_portal_and_auth_sync.py`, `app/test/t115_real_email_and_google_login_test.dart`, `docs/00-start/01-hien-trang.md`, `tasks/T117-*/*`.
- **Source refs đã đọc:** `services/api/app/web/{index.html,portal.js}`, `services/api/app/auth/local_auth.py`, `app/lib/domain/services/real_email_validator.dart`.
- **Điểm tiếp tục:** Chỉnh sửa copy/UI gọn sạch, cập nhật test, chạy `pytest` + `flutter test`, rebuild Docker & verify live `https://api.ieltsoasis.site`, commit & push `origin/main`.

## Cổng trước coding

- [x] Đã rà toàn bộ từ ngữ demo/debug trên Web, Backend và Flutter.
- [x] Đã tạo `spec.md`, `plan.md`, `tests.md` trước khi sửa code.

## Cổng kết thúc

- [x] `pytest` (`6 passed`), `flutter test` (`3/3`), live `https://api.ieltsoasis.site`, `check_docs_links.py`, `check_task_records.py` PASS.
- [x] Chuẩn bị commit & push `origin/main`, ghi SHA vào `handoff.md`.
