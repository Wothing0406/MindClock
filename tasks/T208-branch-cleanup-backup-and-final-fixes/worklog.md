# Nhật ký làm việc — T208

- **2026-12-28:** Khởi tạo `T208`.
- **Root cause `postgres-backup`:** `pg_dump` thỉnh thoảng gặp `Connection refused` (`172.21.0.2/.3/.5/.6`), nhưng lệnh `pg_dump | gzip > file || true` thiếu kiểm tra exit code và không dùng `pipefail` nên `gzip` nén 0 byte thành file 20-byte rỗng.
- **Sửa:** thêm vòng lặp chờ `pg_isready` (10×3s), dump ra `/tmp/*.sql`, kiểm `[ -s ]`, nén ra `.part`, `gzip -t` rồi mới `mv` sang `.sql.gz`; escape `$$` đầy đủ trong `docker-compose.selfhost.yml`.
- **Root cause `test_t149_corpus_analyzer_raw_and_fallback_never_leak_verbatim`:** chỉ riêng dòng `vnhsge_corpus_analyzer.py:525` bị lệch `'distilled_17k_blueprint'` trong khi toàn bộ 4 vị trí còn lại dùng `'blueprint_fallback'` → đồng bộ về `'blueprint_fallback'`.
- **Sửa kwargs `Settings` cũ:** cập nhật `test_f4_u3_u1_upgrade.py` và `test_u2_f3_upgrade.py` sang `_env_file=None`, `app_env='test'`, `local_dev_bearer_uid_fallback=True`, `gemini_mock_mode=True`, `gemini_api_key=SecretStr('')`.
- **Deploy VPS `100.127.204.9`:** upload 2 file, `up -d --build api postgres-backup`, xóa 6 file 20-byte cũ, xác nhận dump mới `400,049` B (`GZIP_OK`), `health` & `Cache-Control` đều chuẩn.
