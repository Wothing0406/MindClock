# Nhật ký thực hiện — T187

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-19 | Khởi tạo task planned để lưu rõ ý tưởng & test plan. | Chờ duyệt bắt đầu code. | Chỉ tạo hồ sơ `T187`. | Chưa chạy (planned). | Hoàn thành `T185`, `T189`, `T186` trước. |
| 2 / 2026-12-19 | Chạy `tsc -b && vite build` lỗi type `subject` / `'mcq'` trong file test mới `t187CalmDiagrams.test.tsx`. | Sai tên field (`subjectCode`) và literal union (`multiple_choice`) của `ChallengeQuestion`. | Sửa mock object trong `t187CalmDiagrams.test.tsx`. | Backend `1 passed in 0.14s`; Web PWA `build` + `9/9 files (30 tests)`. | Đạt AC-1..AC-3, đóng `T187`, chuyển sang `T188`. |
