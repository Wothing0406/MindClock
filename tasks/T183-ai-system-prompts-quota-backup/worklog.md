# Nhật ký thực hiện và vòng sửa — T183

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-18 | Phát hiện `SUBJECT_LIST` trong `AiPracticeAndTutorScreen.tsx` còn cứng 10 môn thiếu `CONG_NGHE_CN`/`CONG_NGHE_NN`. | Danh sách riêng chưa nối với `ALL_THPT_SUBJECTS`. | Chuyển `SUBJECT_LIST` sang map trực tiếp từ `ALL_THPT_SUBJECTS`. | `vitest` PASS 26/26. | Đồng bộ đủ 12 môn trên mọi sub-tab. |
| 2 / 2026-12-18 | Chạy `test_t183_ai_prompts_quota_backup.py` lần 1 gặp `KeyError: 'detail'` ở `429` và `503` khi mock `app.state`. | `main.py` bọc lỗi HTTP bằng `@app.exception_handler` trả thẳng `{'error': ...}` ở top-level và inject Gemini qua `create_app(..., gemini_factory=...)`. | Sửa test đọc `r4.json()['error']`, truyền `gemini_factory`, và simulate reset bằng `row.used_count = 0`. | `pytest` PASS 11/11 (`task-34452`). | Toàn bộ luồng quota/backup/resume chạy chuẩn xác. |
| 3 / 2026-12-18 | `tsc -b` & `vitest` T183 báo `StudentUser` dùng `userId`/`uid` thay cho `id` và nhãn viết hoa `Còn 12/80 lượt`. | Khớp type `StudentUser` và text hiển thị thực tế. | Cập nhật `t183AiQuotaBackup.test.tsx`. | `vite build` + `vitest` 26/26 PASS + `legacy-scan` 0 findings (`task-34458`). | Sẵn sàng commit & push. |
