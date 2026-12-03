# T111 — Áp dụng Apple Store MCP, hoàn thiện Web Giới thiệu & Download Server, đồng bộ CSDL và tối ưu iOS HIG

- **Trạng thái:** `verifying`
- **Mục tiêu:**
  1. Tích hợp hướng dẫn + cấu hình chuẩn `cristianoaredes/mcp-apple-store` (App Store Connect & StoreKit 2 MCP) và áp dụng chuẩn `ios-screens` / `ios-flows` / `ios-review` / `apple-hig-expert` vào app Flutter iOS (`app/`).
  2. Nâng cấp Web Portal giới thiệu & Server Download (`services/api/app/web/` + `docs/download/index.html`) với banner minh họa thiết kế riêng, ngôn ngữ user-friendly chuẩn tiếng Việt, đồng bộ CSDL PostgreSQL (`/v1/auth/*`, `/v1/me`, `/v1/progress/summary`, `/v1/study/sessions*`, `/v1/study-rooms/public`, `/v1/cafe/npc/ask`).
  3. Sửa lỗi container/mount tại `services/api/Dockerfile`, `services/api/docker-compose.yml`, `services/api/app/web_portal.py`, rebuild Docker & kiểm thử trực tiếp trên domain cũ `https://api.ieltsoasis.site` (đảm bảo iOS Safari + TestFlight + Android APK download hoạt động thông suốt).
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày `04/12/2026`.
- **Chủ sở hữu/reviewer:** AI Agent + Người phụ trách MindClock.
- **Phạm vi file dự kiến:**
  - `tasks/T111-apple-store-mcp-web-portal-sync-and-ios-polish/*`
  - `app/lib/app.dart`, `app/lib/ui/core/theme/mindclock_theme.dart`, `app/lib/ui/core/widgets/mindclock_pressable.dart`, `app/lib/ui/features/arena/views/arena_screen.dart`, `app/lib/ui/features/guest_shell/views/alarm_config_screen.dart`, `app/test/t111_ios_hig_and_sync_test.dart`
  - `services/api/Dockerfile`, `services/api/docker-compose.yml`, `services/api/app/web_portal.py`, `services/api/app/web/{index.html,portal.css,portal.js,assets/*}`, `services/api/tests/test_t109_web_portal_and_auth_sync.py`
  - `docs/download/index.html`, `docs/05-future/01-ios.md`, `docs/00-start/01-hien-trang.md`
- **Liên quan:** `T109`, `T110`.
- **Source refs đã đọc:** `AGENTS.md`, `tasks/README.md`, `.agents/skills/{ios-flows,apple-hig-expert,vietnamese-dev,ponytail}/SKILL.md`, `services/api/{Dockerfile,docker-compose.yml,app/web_portal.py,app/routes/auth.py,app/routes/v1.py}`, `app/lib/{app.dart,ui/core/theme/mindclock_theme.dart,ui/features/arena/views/arena_screen.dart,ui/features/guest_shell/views/alarm_config_screen.dart}`.
- **Điểm tiếp tục:** Sinh banner web + sửa iOS HIG + nâng cấp Web Portal DB sync + rebuild Docker & kiểm thử trên `https://api.ieltsoasis.site`.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại.
- [x] Đã phát hiện nguyên nhân gốc domain `https://api.ieltsoasis.site` trả 404 `/play` & `/cafe-assets/*` (`api-api-1` chưa rebuild và `docker-compose.yml`/`Dockerfile` chưa mount `cafe_v2`).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt (trên Windows, Docker & domain live; iOS build/device thật chờ macOS/Apple Secrets).
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường; test không chạy có lý do.
- [x] Docs chuẩn/API/schema được cập nhật nếu hành vi thay đổi.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.
