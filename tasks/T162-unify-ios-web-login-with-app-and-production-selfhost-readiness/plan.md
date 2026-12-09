# Kế hoạch thực hiện — T162

- [x] Khởi tạo hồ sơ `tasks/T162-unify-ios-web-login-with-app-and-production-selfhost-readiness/`.
- [x] Nâng cấp `services/ios_web_api` (`config.py`, `schemas.py`, `security.py`, `repositories/auth_repository.py`, `services/auth_service.py`, `routers.py`) hỗ trợ `selectedSubjects`, kiểm tra email thật (chặn gõ nhầm & mail rác), cầu nối đăng nhập chéo Firebase Auth và Google Sign-In.
- [x] Nâng cấp `apps/ios-pwa` (`AuthScreen.tsx`, `apiClient.ts`, `sw.js` `v6`) đồng bộ giao diện & bước đăng ký giống App Android (Hiện/Ẩn mật khẩu, Nhập lại mật khẩu, chọn Môn học, xác nhận THPT, gợi ý sửa lỗi email).
- [x] Hoàn thiện `deploy/selfhost/docker-compose.selfhost.yml`, `deploy/selfhost/.env.selfhost.example`, thứ tự `depends_on` trong `services/api/docker-compose.yml` và script `scripts/check_hosting_readiness.py`.
- [x] Chạy `pytest` (`4/4 PASS`), `vitest` (`5/5 PASS`), `tsc -b && vite build`, `check_hosting_readiness.py` (`HOSTING_READINESS_OK`), `check_task_records.py`, cập nhật `01-hien-trang.md` và push lên `origin/main`.
