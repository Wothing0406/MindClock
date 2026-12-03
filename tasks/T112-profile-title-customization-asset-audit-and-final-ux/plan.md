# Kế hoạch thực hiện T112

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Tạo task T112 & đọc hợp đồng profile/repository | Đủ context code & DB migration | [x] |
| 2 | Thêm migration `0012_profile_custom_title_and_badge.py`, `TITLE_CATALOG`/`BADGE_CATALOG` + kiểm tra mở khóa trong `profile_showcase_service.py`, `models.py`, `schemas.py`, `routes/v1.py` | `test_migrations_and_data_invariants.py` & `test_t085*` pass | [x] |
| 3 | Cập nhật Flutter `ProfileShowcase`, repository, `PersonalFlowViewModel`, và UI Tab Tôi (`MeGuestScreen`) + sheet tuỳ chỉnh | `flutter analyze` 0 issues, `flutter test` pass | [x] |
| 4 | Nâng cấp Web Portal (`index.html`, `portal.css`, `portal.js`) hiển thị Badges/Items & modal/drawer gắn Danh hiệu/Huy hiệu đồng bộ PostgreSQL | `test_t109*` & `pytest` pass | [x] |
| 5 | Rebuild Docker `api`, chạy live E2E trên `https://api.ieltsoasis.site`, docs check & push `origin/main` | Live test & CI checks xanh | [x] |
