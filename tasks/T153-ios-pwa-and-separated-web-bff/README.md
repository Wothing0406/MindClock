# T153 — Web App (PWA Tối Ưu iPhone/Safari) & Tách Riêng Web BFF API Đồng Bộ Thời Gian Thực Với Android

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Tách riêng cơ sở Web BFF API (`services/ios_web_api/`) & Frontend React + TypeScript + Vite PWA (`apps/ios-pwa/`)** chạy container/port độc lập khỏi `services/api`, nhưng **dùng chung PostgreSQL 16 + Redis 7 và chuẩn xác thực `users`/`local_auth_accounts` (`scrypt` + `HS256`)** với ứng dụng Android hiện có.
  2. **Đồng bộ thời gian thực 2 chiều iPhone ↔ Android:** Mọi thay đổi về giờ báo thức (`alarms`), lời mời nhóm & kèo hẹn giờ học (`commitment_group_invites`, `group_study_schedules`), tiến độ giải bài và trạng thái `"Đã dậy & hoàn thành"` (`alarm_sessions`, `attempts`, `xp_ledger`, `commitment_pet_care`) cập nhật tức thì qua PostgreSQL + Redis Pub/Sub + WebSocket.
  3. **Cầu nối Đồng hồ gốc iPhone qua Phím tắt (`shortcuts://run-shortcut`):**
     - Cấu hình mặc định `MindClock_Alarm` + biến môi trường `IOS_SHORTCUT_ICLOUD_URL` / `IOS_SHORTCUT_NAME`.
     - Phát URL Scheme `shortcuts://run-shortcut?name=MindClock_Alarm&input=text&text=HH:MM|Nhãn|USER_ID` và xử lý deep-link mở ngược `?action=start-challenge&alarmId=...` vào thẳng màn hình giải bài một tay.
  4. **Đủ 3 màn hình bắt buộc, 100% ngôn ngữ tự nhiên (cấm nhãn kỹ thuật/số liệu giả) và xử lý trọn vẹn 4 trạng thái UI + 4 trường hợp biên trên iPhone/Safari.**
- **Phạm vi file chính:**
  - `services/api/alembic/versions/0015_ios_alarm_sync_and_group_schedules.py`
  - `services/api/app/db/models.py`
  - `services/ios_web_api/**` (Clean Architecture: `routers -> services -> repositories`, `Dockerfile`, `.dockerignore`, `tests/`)
  - `apps/ios-pwa/**` (React + TypeScript + Vite PWA, `sw.js`, `Dockerfile`, `nginx.conf`, `src/__tests__/`)
  - `deploy/selfhost/docker-compose.ios-web.yml`, `deploy/selfhost/.env.ios-web.example`
  - `docs/05-future/01-ios.md`, `docs/00-start/01-hien-trang.md`

## Cổng trước coding
- [x] Đã chốt kiến trúc cùng người dùng (Web BFF riêng + React Vite PWA riêng + chung PostgreSQL/Redis + `MindClock_Alarm`).
- [x] Đã xuất mục `[Phân tích & Mở rộng]` (sơ đồ luồng dữ liệu đồng bộ, 4 trạng thái UI, 4 trường hợp biên a/b/c/d).
- [x] Khởi tạo đầy đủ `spec.md`, `plan.md`, `tests.md`.

## Cổng kết thúc
- [x] Acceptance trong `spec.md` đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` ghi kết quả chạy thật (`pytest` + `vitest` + `vite build`).
- [x] Cập nhật `docs/05-future/01-ios.md` & `docs/00-start/01-hien-trang.md`.
- [x] Commit & push `T153` lên `origin/main` và ghi SHA vào `handoff.md`.
