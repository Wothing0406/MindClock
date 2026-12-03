# T112 — Tùy chỉnh Profile & Gắn Danh hiệu/Huy hiệu, Rà soát Asset còn thiếu & Hoàn thiện UI/UX Web/App/Game

- **Trạng thái:** `verifying`
- **Mục tiêu:**
  1. Bổ sung hệ thống **tùy chỉnh Profile & Gắn Danh hiệu / Huy hiệu trưng bày** xuyên suốt PostgreSQL (`alembic 0012` + `PATCH /v1/me` + `GET /v1/profile/showcase`), Mobile App Android/iOS (`MeGuestScreen` + sheet tuỳ chỉnh trực tiếp), và Web Portal (`index.html`, `portal.js`).
  2. Tận dụng ngay **6 PNG Huy hiệu & 16 PNG Vật phẩm** đã có trong `app/assets/cafe_v2/{badges,items}/` lên cả Profile Tab Tôi và Web Showcase, đồng thời lập bảng rà soát chính xác những asset còn thiếu/chưa đóng gói (`T104` 8 NPC phụ gặp 503 khi cắt 16f, `assets/cafe_v2/audio/` + `clocks`/`fx`/`props`/`tilesets`/`ui` chưa đóng gói vào mobile `pubspec.yaml`).
  3. Chạy `alembic upgrade head` lên PostgreSQL live, rebuild Docker `api-api-1`, test live trên `https://api.ieltsoasis.site`, test full `pytest` & `flutter test` rồi push lên `origin/main`.
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày `04/12/2026`.
- **Chủ sở hữu/reviewer:** AI Agent + Người phụ trách MindClock.
- **Phạm vi file dự kiến:**
  - `services/api/alembic/versions/0012_profile_custom_title_and_badge.py`
  - `services/api/app/db/models.py`, `schemas.py`, `routes/v1.py`, `services/profile_showcase_service.py`
  - `services/api/app/web/{index.html,portal.css,portal.js}`
  - `services/api/tests/test_t085_profile_showcase_and_weekly_leaderboard.py`, `test_migrations_and_data_invariants.py`, `test_t109_web_portal_and_auth_sync.py`
  - `app/lib/domain/models/personal_flow_models.dart`, `domain/services/personal_flow_repository.dart`, `data/repositories/{remote,debug_fixture}_personal_flow_repository.dart`
  - `app/lib/ui/features/personal_flow/view_models/personal_flow_view_model.dart`, `ui/features/guest_shell/views/me_guest_screen.dart`
  - `app/test/t112_profile_title_customization_test.dart`, `docs/00-start/01-hien-trang.md`, `tasks/T112-*/*`
- **Liên quan:** `T085`, `T104`, `T105`, `T111`.
- **Source refs đã đọc:** `AGENTS.md §3-4`, `services/api/app/services/profile_showcase_service.py`, `services/api/app/db/models.py`, `app/lib/ui/features/guest_shell/views/me_guest_screen.dart`.
- **Điểm tiếp tục:** Thêm migration 0012 + catalog danh hiệu/huy hiệu server + sheet tùy chỉnh trên App & Web.

## Cổng trước coding

- [x] Đã rà soát toàn bộ `assets/cafe_v2/` vs `app/assets/cafe_v2/` & `pubspec.yaml`.
- [x] Đã đọc `profile_showcase_service.py`, `UserCommunityProfile`, `me_guest_screen.dart`, `test_migrations_and_data_invariants.py`.
- [x] Đã tạo `spec.md`, `plan.md`, `tests.md` trước khi sửa code.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt.
- [x] Các bước `plan.md` hoàn tất.
- [x] `tests.md` ghi đủ kết quả thực.
- [x] Docs hiện trạng cập nhật & `handoff.md` có SHA git đã push.
