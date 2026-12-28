# Kế hoạch thực hiện — T208

| Bước | Việc làm | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Chẩn đoán `Connection refused` của `postgres-backup` trên VPS `dell` & kiểm tra `blueprint_fallback` | Rõ root cause | [x] |
| 2 | Sửa `deploy/selfhost/docker-compose.selfhost.yml` (`postgres-backup` an toàn + đúng escape `$$`), `vnhsge_corpus_analyzer.py:525` & 2 file test legacy | `pytest` pass, `compose config -q` OK | [x] |
| 3 | Chạy full test local (`pytest`, Godot, `vitest` + `vite build`, `flutter analyze`, `check_task_records.py`) | Tất cả xanh | [x] |
| 4 | Commit & push `T208` lên `main`; xóa 2 nhánh phụ `Long` & `long` trên `origin` + ref local | `git ls-remote --heads origin` chỉ còn `main` | [x] |
| 5 | Deploy lên VPS `100.127.204.9`, chạy thử 1 lượt backup thật và kiểm chứng endpoint live | File `.sql.gz` 400,049 B (`gzip -t` OK) & `health` OK | [x] |
