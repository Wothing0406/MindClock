# Nhật ký thực hiện — T189

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-19 | Khởi tạo task planned để lưu rõ ý tưởng & test plan. | Chờ duyệt bắt đầu code. | Chỉ tạo hồ sơ `T189`. | Chưa chạy (planned). | Hoàn thành `T185` trước. |
| 2 / 2026-12-19 | Triển khai models + migration `0021`, `sprint_scheduler_service.py`, hook archive Ma trận, 5 endpoint và UI Web PWA gọn. | — | Sửa `models.py`, `schemas.py`, `v1.py`, `matrix_ingestion_service.py`, `types.ts`, `apiClient.ts`, `ExamMatrixVaultPanel.tsx`; thêm `0021`, `sprint_scheduler_service.py`, `test_t189_group_sprint_alarm_sync.py`. | Backend `2 passed in 6.40s`; Web PWA `build` + `8/8 files (27 tests)`. | Đạt AC-1..AC-5, đóng `T189`, chuyển sang `T186`. |
