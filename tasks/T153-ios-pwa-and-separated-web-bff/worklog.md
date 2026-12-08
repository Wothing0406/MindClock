# Worklog T153

## 2026-12-08
- Chốt kiến trúc với người dùng: tách riêng **Web BFF API (`services/ios_web_api/`, cổng `8010`)** và **React + TypeScript + Vite PWA (`apps/ios-pwa/`, cổng `5174` / `8088`)** thành 2 cơ sở độc lập khỏi `services/api`, dùng chung **PostgreSQL 16 & Redis 7** với bản Android, tên Phím tắt mặc định `MindClock_Alarm`.
- Xuất phân tích `[Phân tích & Mở rộng]` (luồng dữ liệu đồng bộ, 4 trạng thái UI, 4 trường hợp biên a/b/c/d).
- Tạo migration `0015_ios_alarm_sync_and_group_schedules.py` bổ sung 4 bảng snake_case chuẩn hóa (`ios_alarm_sync_states`, `group_study_schedules`, `group_study_schedule_members`, `web_auth_handoffs`).
- Triển khai `services/ios_web_api/` theo Clean Architecture (`routers -> services -> repositories`), envelope `{ success, data, error }`, truy vấn batch JOIN/IN triệt tiêu N+1, phân trang cursor, WebSocket `/ws/realtime` + Redis Pub/Sub.
- Triển khai `apps/ios-pwa/` (React + TypeScript + Vite PWA + Service Worker `sw.js`) gồm đủ 3 màn hình tối ưu một tay trên iPhone/Safari, 100% ngôn ngữ tự nhiên cho học sinh, xử lý đủ 4 trường hợp biên.
- Viết Multi-Stage `Dockerfile` (`non-root`, `.dockerignore`, `HEALTHCHECK`) cho cả 2 service và `deploy/selfhost/docker-compose.ios-web.yml`.
- Chạy `pytest` (`2/2 passed`), `vitest` (`4/4 passed`), bổ sung `src/vite-env.d.ts` và chạy `tsc -b && vite build` thành công.
