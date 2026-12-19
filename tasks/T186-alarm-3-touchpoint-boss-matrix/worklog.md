# Nhật ký thực hiện — T186

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-19 | Khởi tạo task planned để lưu rõ ý tưởng & test plan. | Chờ duyệt bắt đầu code. | Chỉ tạo hồ sơ `T186`. | Chưa chạy (planned). | Hoàn thành `T185` & `T189` trước. |
| 2 / 2026-12-19 | Chạy pytest `test_t186_boss_matrix_3_touchpoints.py` lỗi `NameError: name 'store' is not defined`. | Route `post_matrix_checkpoint_question` thiếu khởi tạo `FirestoreBankStore(db, settings=settings)`. | Thêm `settings: Settings = Depends(get_settings)` và `store = FirestoreBankStore(db, settings=settings)`. | Backend `1 passed in 12.42s`; Web PWA `build` + `8/8 files (27 tests)`. | Đạt AC-1..AC-4, đóng `T186`, chuyển sang `T187`. |
