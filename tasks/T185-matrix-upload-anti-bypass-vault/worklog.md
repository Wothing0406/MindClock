# Nhật ký thực hiện — T185

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-19 | Khởi tạo task planned để lưu rõ ý tưởng & test plan. | Chờ duyệt bắt đầu code. | Chỉ tạo hồ sơ `T185`. | Chưa chạy (planned). | Chờ user duyệt chuyển sang code. |
| 2 / 2026-12-19 | Chạy pytest `test_t185_matrix_anti_bypass_vault.py` lỗi collection `NameError: Float`. | `ExamMatrixCell.weight_points` dùng `Float` chưa import trong `models.py`. | Import `Float` từ `sqlalchemy` trong `services/api/app/db/models.py`. | Lỗi `AttributeError: User.firebase_uid` trong test. | Cột thật là `User.auth_subject`. |
| 3 / 2026-12-19 | Sửa test dùng `User.auth_subject` và bổ sung kiểm tra `413`/`415` cho TC-3. | Đồng bộ với schema thực tế và đủ TC-1..TC-6. | Sửa `services/api/tests/test_t185_matrix_anti_bypass_vault.py`. | Backend `5 passed in 11.57s`; Web PWA `build` + `8/8 files (27 tests)` + `0 findings`. | Đạt AC-1..AC-4, đóng `T185`, chuyển sang `T189`. |
