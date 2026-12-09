# Kiểm thử — T162

- **Ngày & Môi trường:** `2026-12-09`, Windows 11, Python 3.11/3.13, Vitest 2.1.9, Vite 6.4.6.

| Mã TC | Đối chiếu AC | Lệnh / Bước kiểm tra | Kết quả mong đợi | Kết quả thực tế |
| --- | --- | --- | --- | --- |
| TC1 | AC1, AC2 | `PYTHONPATH=services/ios_web_api python -m pytest services/ios_web_api/tests -q` | Đăng ký lưu đúng `selectedSubjects`, chặn `gmai.com`/mail rác, liên thông token & cầu nối Auth PASS | **PASS** (`4 passed in 9.80s`) |
| TC2 | AC1 | `npm test -- --run` & `npm run build` trong `apps/ios-pwa` | `AuthScreen` hiển thị đầy đủ trường giống App, `0` từ kỹ thuật cấm, build sạch | **PASS** (`5/5 tests passed`, `vite build` sạch lỗi) |
| TC3 | AC3 | `python scripts/check_hosting_readiness.py` | Kiểm tra cấu trúc `docker-compose.selfhost.yml`, `.env.selfhost.example`, 3/3 Dockerfile multi-stage non-root, 16 Alembic migrations, Godot Web bundle & APK sẵn sàng | **PASS** (`HOSTING_READINESS_OK`) |
