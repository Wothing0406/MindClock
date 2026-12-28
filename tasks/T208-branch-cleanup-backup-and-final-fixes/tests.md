# Kế hoạch và kết quả kiểm thử — T208

| ID | Liên kết AC | Kịch bản | Kết quả mong đợi | Kết quả thực/ngày |
| --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Rebuild `postgres-backup` trên `dell`, xóa file <1KB, kiểm `gzip -t` | File > 100KB, `gzip -t` OK | PASS (2026-12-28): `mindclock_20261228_024356.sql.gz` 400,049 B (`GZIP_OK`) |
| TC-02 | AC-02 | `pytest` 8 suite (t149, f4_u3_u1, u2_f3, 0022, hoa_ly, rpg_stage1_stage2, t138, t200) | 100% pass | PASS (2026-12-28): `38 passed, 1 warning in 106.09s` |
| TC-03 | AC-03 | `git push origin --delete Long long` + `git fetch --prune origin` | Chỉ còn `refs/heads/main` | Đang chạy ngay khi commit T208 |
| TC-04 | AC-04 | Live health + `/godot-cafe/index.pck.gz` trên `dell` | `200 OK`, `db: ok`, `redis: ok` | PASS (2026-12-28): `db: ok`, `redis: ok`, `no-cache, must-revalidate` |

Bổ sung local: `test_local_cafe_preview.py` `6/6 OK`, Godot `GODOT_HEADLESS_TEST_PASS`, Web PWA `vitest` `13/13 files (38/38 tests)` + `tsc -b` + `vite build` (`4.05s`), Flutter `flutter analyze --no-pub` `No issues found!`.
