# Plan T153

- [x] Bước 1: Xuất `[Phân tích & Mở rộng]` (luồng đồng bộ DB Android ↔ Web iOS, 4 trạng thái UI, 4 trường hợp biên a/b/c/d) và khởi tạo hồ sơ `tasks/T153-ios-pwa-and-separated-web-bff/`.
- [x] Bước 2: Tạo Alembic migration `0015_ios_alarm_sync_and_group_schedules.py` và xây dựng service Web BFF tách riêng tại `services/ios_web_api/` (Clean Architecture, chung PostgreSQL/Redis với Android, Auth + Handoff Safari→MH chính, Alarms + iOS Shortcut state, Group Study Schedules + Conflict detection, 3-format Challenge + Realtime WebSocket).
- [x] Bước 3: Xây dựng project frontend độc lập `apps/ios-pwa/` (React + TypeScript + Vite PWA + Service Worker offline deck + IndexedDB/localStorage outbox) với 3 màn hình tối ưu một tay cho iPhone/Safari và 100% ngôn ngữ tự nhiên.
- [x] Bước 4: Đóng gói Multi-Stage `Dockerfile` (`non-root`, `.dockerignore`, `HEALTHCHECK`) cho `services/ios_web_api` & `apps/ios-pwa` cùng `deploy/selfhost/docker-compose.ios-web.yml` tách mạng `bridge` internal/public.
- [x] Bước 5: Viết và chạy kiểm thử tự động (`pytest` cho `services/ios_web_api` + `vitest` & `npm run build` cho `apps/ios-pwa`), cập nhật docs, kiểm tra `check_task_records.py` và commit/push lên `origin/main`.
