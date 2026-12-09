# Kiểm thử — T167

| Mã TC | Đối chiếu AC | Lệnh / Bước kiểm tra | Kết quả mong đợi | Kết quả thực tế |
| --- | --- | --- | --- | --- |
| TC1 | AC1, AC4 | `.\services\api\.venv\Scripts\python.exe -m pytest services\ios_web_api\tests -v` | Toàn bộ test backend PASS | **PASS** (`5 passed in 5.92s`, `2026-12-09`) |
| TC2 | AC1, AC2, AC3 | `npm test -- --run` & `npm run build` trong `apps/ios-pwa` (kiểm tra `StreakFlameBanner`, `FloatingMiniPetOverlay` kéo thả, `CommitmentGroupsModal` `/v1/commitment-groups/me` với duyệt thành viên/báo bận/giải tán nhóm, `StudyRoomsPanel` lọc lớp/còn chỗ/AI 2D, nhập TKB nhiều dòng, kiểm tra tự động `0` từ kỹ thuật cấm & giới hạn microcopy nút 2–4 từ) | Toàn bộ unit/UI test PASS, TypeScript + Vite build sạch lỗi | **PASS** (`4 passed (4)`, mọi nút hành động `<= 4` từ, `0` từ kỹ thuật cấm, `tsc -b && vite build` `✓ built in 3.19s`, `2026-12-09`) |
| TC3 | AC2, AC4 | `check_hosting_readiness.py`, deploy lên VPS `100.127.204.9`, kiểm tra 6/6 container healthy & xác minh live HTTPS (`sw.js` `v10`, `/assets/pet-mam/stage-1.webp`, `/assets/avatars/avatar_cu_meo.png`, `/assets/mindclock-ai/focused.webp`, `/api/v1/health`, `/v1/health`) | Live HTTPS trả `200 OK`, asset gốc & giao diện mới hoạt động đồng bộ | **PASS** (`HOSTING_READINESS_OK`, `SW_V10=True PET=200 AVATAR=200 AI=200 BFF=200 API=200`, `2026-12-09`) |
