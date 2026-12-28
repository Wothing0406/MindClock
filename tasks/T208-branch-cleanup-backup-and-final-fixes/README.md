# T208 — Dọn 2 nhánh phụ `Long`/`long`, sửa backup Postgres VPS & làm sạch 3 test lỗi

- **Trạng thái:** `done`
- **Mục tiêu:** Đóng nốt toàn bộ hạng mục sau `T200`: (1) sửa lỗi root-cause backup `postgres-backup` trên VPS `dell` tạo file rỗng 20-byte; (2) sửa 3 test lỗi (`test_t149_corpus_analyzer_raw_and_fallback_never_leak_verbatim`, `test_f4_u3_u1_upgrade.py`, `test_u2_f3_upgrade.py`); (3) test local toàn bộ, push `main`, xóa hẳn 2 nhánh phụ `Long` & `long` trên GitHub (+ ref local cũ) và deploy/verify trên VPS `100.127.204.9`.
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày `28/12/2026`.
- **Phạm vi file thay đổi:** `deploy/selfhost/docker-compose.selfhost.yml`, `services/api/app/services/vnhsge_corpus_analyzer.py`, `services/api/tests/test_f4_u3_u1_upgrade.py`, `services/api/tests/test_u2_f3_upgrade.py`, `tasks/T208-branch-cleanup-backup-and-final-fixes/*`.
- **Liên quan:** `T200-port-long-fixes-and-security`.
- **Điểm tiếp tục:** Đã xong toàn bộ; chỉ còn cân nhắc kiểm tra trình duyệt thật qua Cloudflare và build/test APK trên máy Android thật khi cần.

## Cổng kết thúc
- [x] AC-01: `postgres-backup` retry `pg_isready`, dump file tạm + `gzip -t` + atomic `mv`; tạo `mindclock_20261228_024356.sql.gz` (400,049 B, `GZIP_OK`), xóa sạch 6 file 20-byte cũ.
- [x] AC-02: `pytest` 8 suite (`38/38 passed`, không override env).
- [x] AC-03: Đã xóa `refs/heads/Long` và `refs/heads/long` trên `origin` + dọn ref local.
- [x] AC-04: VPS `100.127.204.9` healthy (`/v1/health`, `/health`, `/godot-cafe/index.pck.gz` `200 OK`, `Cache-Control: no-cache, must-revalidate`).
