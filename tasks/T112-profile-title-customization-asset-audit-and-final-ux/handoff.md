# Bàn giao T112

- **Trạng thái cuối:** `verifying` (đã hoàn tất & test live trên PostgreSQL/Web/Flutter Windows; còn các asset PNG/âm thanh thuộc `T104` và phần test thiết bị iOS/Android thật thuộc `T110`/`T111`).
- **Đã làm:**
  - Backend + Alembic `0012_profile_custom_title_and_badge.py`: thêm `equipped_title_id`, `equipped_badge_id`, catalog 8 danh hiệu & 6 huy hiệu (khớp PNG thật), xác thực mở khóa từ server.
  - App Flutter (`MeGuestScreen` + `PersonalFlowViewModel` + Repository + Models): hiển thị ảnh Huy hiệu cạnh Danh hiệu + sheet **Tuỳ chỉnh Danh hiệu & Huy hiệu** sync 2 chiều PostgreSQL.
  - Web Portal (`index.html`, `portal.css`, `portal.js`): thêm Showcase **6 Nhân vật | 6 Huy hiệu Danh hiệu | 8 Vật phẩm Cafe**, modal tuỳ chỉnh Hồ sơ/Danh hiệu/Huy hiệu trên Web & HUD, rebuild Docker & chạy test live trên `https://api.ieltsoasis.site`.
- **Test đã chạy:**
  - `flutter analyze --no-pub`: `0 issues`.
  - `flutter test --no-pub test/t112_profile_title_customization_test.dart test/t085_profile_showcase_test.dart test/account_sync_and_delete_test.dart test/t111_ios_hig_and_sync_test.dart test/t109_ios_platform_wiring_test.dart test/t110_ios_testflight_config_test.dart`: `13/13 PASS`.
  - `pytest` (`test_t109`, `test_t085`, `test_migrations_and_data_invariants`, `test_t088`): `9 passed, 1 skipped`.
  - Live `https://api.ieltsoasis.site` (`verify_live_domain.py`): `200 OK` + Alembic `0012_profile_title_badge` + DB sync roundtrip PASS.
  - `check_docs_links.py` & `check_task_records.py`: xác minh ngay trước commit.
- **Asset còn thiếu đã kiểm kê:**
  - `T104` `8` NPC phụ chưa cắt đủ bộ animation 16 frames (gặp HTTP `503` khi gen).
  - `assets/cafe_v2/audio/` đã phát trên Web (`/cafe-audio/*`), chưa đóng gói trong `app/pubspec.yaml` cho Mobile.
  - `6` badge PNGs hiện tại là icon pixel nhỏ (`313–349 bytes`), chưa có bản HD vector lớn nếu muốn dùng ở banner lớn.
- **Điểm tiếp tục chính xác:** Nếu muốn bổ sung full animation cho 8 NPC còn lại, mở `tasks/T104-cafe-v2-asset-pack-generation/plan.md` chạy tiếp từ `3.3 ms-vy-anh`; bản release iOS/Android tiếp theo chạy workflow CI trên GitHub Actions.
- **Git:** `main` -> `origin/main`, commit task `b5a3ab0` (`b5a3ab069d1468f5e4568099886ed087450756cb`).
