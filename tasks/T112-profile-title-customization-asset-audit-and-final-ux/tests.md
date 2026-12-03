# Kế hoạch và kết quả kiểm thử T112

| ID | Liên kết AC | Kịch bản | Kết quả mong đợi | Môi trường | Kết quả thực |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | `GET /v1/profile/showcase` & `GET /v1/me` | Có `equippedTitleId`, `equippedBadgeId`, `availableTitles`, `availableBadges` | `pytest` (`2026-12-04`) | **PASS** (`9 passed, 1 skipped` với `test_migrations_and_data_invariants` + `test_t085` + `test_t109` + `test_t088`) |
| TC-02 | AC-02 | `PATCH /v1/me` equip unlocked vs locked title/badge | Unlocked lưu & persist; locked trả lỗi rõ `403`, invalid trả `422` | `pytest` + live (`2026-12-04`) | **PASS** |
| TC-03 | AC-03 | Widget test `MeGuestScreen` ở 320dp 200% chọn danh hiệu & badge | Cập nhật UI + gọi `syncProfileCustomization`, 0 overflow | `flutter test` (`2026-12-04`) | **13/13 PASS** + `flutter analyze`: **0 issues** |
| TC-04 | AC-04 | Web Portal `/` kiểm tra phần Badges/Items & chỉnh Danh hiệu | Đủ DOM IDs, ảnh badge/item load 200, `PATCH /v1/me` đồng bộ | `pytest` + live (`2026-12-04`) | **PASS** |
| TC-05 | AC-05 | `alembic upgrade head` (`0012_profile_title_badge`) + Docker rebuild + live E2E `https://api.ieltsoasis.site` | `compare_metadata == []`, live HTTP + DB roundtrip PASS & cleanup | Docker + Tunnel (`2026-12-04`) | **PASS** (`alembic_version = 0012_profile_title_badge`, test user cleaned) |
