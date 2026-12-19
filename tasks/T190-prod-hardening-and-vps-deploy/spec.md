# Đặc tả T190 — Hardening trước deploy Production VPS

- **AC-1:** Sửa `postgres-backup` đặt sai dưới `networks:` sang dưới `services:` trong `deploy/selfhost/docker-compose.selfhost.yml`.
- **AC-2:** Trạng thái `mid_check_seen` (`T186`) và `group_pixel_chat` (`T188`) dùng Redis khi có `REDIS_URL`, fallback in-memory an toàn khi không có Redis.
- **AC-3:** `FocusShiftScreen.tsx` hiển thị `PixelStudyReceiptCard` thật sau khi hoàn tất chốt ca và gửi 3 tín hiệu 1 chạm pixel nếu có nhóm; `ExamMatrixVaultPanel.tsx` tab `Mẫu chung` gọi `GET /v1/lobby/matrix-templates`.
- **AC-4:** Deploy lên VPS `100.127.204.9` (`/home/quang/MindClock`), chạy `alembic upgrade head` tới `0021_study_sprints_and_alarm_sync`, tất cả container `healthy` và origin HTTP `200 OK`.
