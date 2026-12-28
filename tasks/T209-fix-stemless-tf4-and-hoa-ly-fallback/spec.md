# Đặc tả nhiệm vụ — T209

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | `ios_web_api` chuẩn hóa câu `evolving_firestore_docs` có `contextPassageVi` | `prompt` luôn chứa đầy đủ `contextPassageVi` + `stem`, không làm mất số liệu; loại bỏ bản ghi placeholder `"cân bằng hệ thống"` / `"Phần giá trị hữu ích"` | TC-01 |
| AC-02 | `vnhsge_dynamic_backup` sinh câu `TRUE_FALSE` cho `HOA_HOC` / `VAT_LY` | Trả câu Hóa/Lý thật có đầy đủ số liệu/phản ứng ngay trong `stem`, không rơi vào template `"cân bằng hệ thống"` | TC-02 |
| AC-03 | Production PostgreSQL `evolving_firestore_docs` | Xóa sạch 38 bản ghi placeholder lệch môn (`HOA_HOC`/`VAT_LY` chứa `"cân bằng hệ thống"`), `COUNT(*)` còn 0 | TC-03 |
| AC-04 | Deploy VPS + kiểm thử live web server | `/v1/health`, `/health`, `/api/v1/health` và kiểm tra UI thực tế trả HTTP `200`, console sạch lỗi | TC-04 |
