# Nhật ký thực hiện và vòng sửa T109

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-04 | Chạy `flutter create --platforms=ios --no-overwrite .`, tạo Swift bridges, xây `web_portal.py` + `web/{index.html,portal.css,portal.js}`, chạy `pytest` ban đầu fail 1 ở `/v1/auth/register` (`422`) | Mật khẩu test `Password123` thiếu ký tự đặc biệt theo `is_strong_password`; dùng `innerHTML` ở danh sách phòng web dễ rủi ro XSS | Sửa form label mật khẩu + test dùng `Password@123`; chuyển render phòng học sang DOM `textContent` | `pytest`: **33 passed, 0 failed**; `flutter analyze`: **0 issues**; `flutter test --no-pub -j 1`: **244/244 PASS** | Cập nhật docs, kiểm tra `check_docs_links.py` & `check_task_records.py`, commit + push |
