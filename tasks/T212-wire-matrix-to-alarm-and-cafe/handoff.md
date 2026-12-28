# Handoff — T212

- **Trạng thái:** `done`
- **Ngày hoàn tất:** 2026-12-28
- **Tóm tắt thay đổi:**
  - `services/ios_web_api/app/db.py`: mirror read-only `ExamMatrix` & `ExamMatrixCell` đúng 1:1 schema `services/api`.
  - `services/ios_web_api/app/repositories/challenge_repository.py` + `services/ios_web_api/app/services/challenge_service.py`: thêm `find_active_matrix_context()` (cá nhân trước, sau đó nhóm active, cô lập user lạ, ưu tiên ô còn `armor_remaining > 0`), ưu tiên câu hỏi khớp chủ đề trong `load_challenge_deck()`, trả trường tùy chọn `activeMatrix` trên `GET /api/v1/challenges/wake`.
  - `apps/ios-pwa/src/lib/apiClient.ts` + `WakeChallengeScreen.tsx`: hiển thị nhãn gọn `Theo ma trận: <tên>` khi có `activeMatrix`.
  - `apps/ios-pwa/src/components/CafeGameScreen.tsx`: tự động tải ma trận `active` (`personal` → `group`) và truyền `activeMatrixId/Title/Subject/Topics` vào `hostPayload` của Godot (im lặng khi guest hoặc lỗi mạng).
  - `game_godot/scripts/cafe_state.gd` + `cafe_main_controller.gd`: lưu/lọc `active_matrix_*`, `fetch_online_active_matrix()`, ưu tiên topic trong bộ đề `TOAN` offline, gửi `matrixId` + `topicId` lên `/v1/exams/generate*` (đã hỗ trợ sẵn), hiện nhãn `· Ma trận: <tên>` trên thanh môn Solo và tiêu đề câu hỏi.
- **Kiểm thử (2026-12-28):**
  - `pytest services/ios_web_api`: `9/9 passed` (gồm `test_t212_matrix_alarm_priority.py`).
  - Godot headless: `GODOT_HEADLESS_TEST_PASS` & `T212_ACTIVE_MATRIX_PASS` (`exit 0`).
  - Web PWA (`apps/ios-pwa`): `tsc -b`, `vitest run`, `vite build` (`3.88s`).
  - Live VPS `100.127.204.9`: `selfhost-ios-web-api-1` & `selfhost-ios-pwa-1` `healthy`; `ROOT=200`, `CAFE_HTML=200`, `CAFE_PCK_GZ=200` (`11,334,649` B), `AUTH_PROVIDERS=200`, `WAKE_NOAUTH=401`; query read-only prod DB `MATRICES= 0 CELLS= 0` (khớp schema).
- **Rủi ro / Việc chưa làm:**
  - App Flutter Android (`app/lib/`) chưa có UI/API Ma trận đề cương.
  - Đã nối **chọn câu & nhãn hiển thị** vào Báo thức sáng và Quán Cafe; chưa tự động trừ giáp ma trận khi trả lời đúng trong Báo thức/Cafe (vẫn trừ giáp tại nút `Phá giáp` / `Mở khóa ca` trong `ExamMatrixVaultPanel`).
  - Chưa chạy chụp GPU Godot cho nhãn `· Ma trận:` mới (chỉ kiểm logic headless & export WebGL2).
- **Điểm tiếp tục chính xác:** Đưa UI/API Ma trận đề cương sang Flutter Android (`app/lib/`) hoặc nối trừ giáp trực tiếp từ kết quả Báo thức/Cafe (`checkpoint-submit`).
