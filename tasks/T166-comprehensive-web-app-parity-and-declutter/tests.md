# Kiểm thử — T166

| Mã TC | Đối chiếu AC | Lệnh / Bước kiểm tra | Kết quả mong đợi | Kết quả thực tế |
| --- | --- | --- | --- | --- |
| TC1 | AC2, AC4 | `.\services\api\.venv\Scripts\python.exe -m pytest services\ios_web_api\tests -v` (gồm test tạo/sửa báo thức 2 chế độ `mini_quiz` / `short_review` / `normal` có `snoozeMinutes=5`, 10 môn THPT + đổi mật khẩu khi đang đăng nhập) | Toàn bộ test backend PASS | **PASS** (`5 passed in 6.12s`, `2026-12-09`) |
| TC2 | AC1, AC2, AC3 | `npm test -- --run` & `npm run build` trong `apps/ios-pwa` (kiểm tra cấu trúc 3 Tab chuẩn App, không lặp UI, xóa hộp chat giả, Onboarding kế hoạch học, Sửa báo thức 2 chế độ + Hoãn 5p, Vé Phá Chuông, Luyện đề 10 môn `3/12/22` câu, Phòng học, Giao hữu 1v1, Cafe `idToken` bridge, Hồ sơ & Cài đặt, `0` từ kỹ thuật cấm) | Toàn bộ unit/UI test PASS, bundle TypeScript + Vite build sạch lỗi | **PASS** (`4 passed (4)`, `tsc -b && vite build` `✓ built in 3.06s`, `0` từ kỹ thuật cấm, `2026-12-09`) |
| TC3 | AC4 | Deploy lên VPS `100.127.204.9`, kiểm tra 6/6 container healthy & xác minh live HTTPS (`sw.js` `v9`, `/api/v1/health`, `/v1/health`) | Live HTTPS trả `200 OK`, giao diện mới hoạt động đồng bộ | **PASS** (`HOSTING_READINESS_OK`, deploy VPS `100.127.204.9` healthy, `2026-12-09`) |
