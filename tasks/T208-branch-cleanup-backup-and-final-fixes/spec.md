# Đặc tả nhiệm vụ — T208

## Yêu cầu kiểm chứng được
| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Chạy `postgres-backup` trên `deploy/selfhost/docker-compose.selfhost.yml` | Dump ra file tạm, kiểm tra `pg_dump` thành công & file > 0 byte trước khi `gzip` + `mv`; không tạo file 20-byte rỗng; backup thực tế trên VPS `dell` tạo file hợp lệ | TC-01 |
| AC-02 | Chạy `pytest` trên `test_t149_vnhsge_pipeline_and_npc_tts.py`, `test_f4_u3_u1_upgrade.py`, `test_u2_f3_upgrade.py` (không override env) | Tất cả test pass xanh 100% | TC-02 |
| AC-03 | Xóa 2 nhánh phụ `Long` và `long` trên GitHub & local `refs/remotes/origin/Long` | `git ls-remote --heads origin` chỉ còn `refs/heads/main`; `git fetch origin` sạch không collision trên Windows | TC-03 |
| AC-04 | Triển khai & kiểm chứng VPS `100.127.204.9` | `postgres-backup` healthy/có dump hợp lệ mới, `api` & `ios-pwa` healthy, `/v1/health` OK, `/godot-cafe/*` `200 OK` | TC-04 |
