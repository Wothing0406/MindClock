# Kế hoạch và kết quả kiểm thử T104

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Kiểm tra trực quan từng map (`1.1`–`1.4`) | Đúng mood từng phòng, không có nhân vật/text/UI, lối đi rõ | Mở ảnh trực tiếp bằng `read_file` | `1.1`, `1.2`, `1.3`, `1.4` ĐẠT 4/4 (03–04/12/2026) |
| TC-02 | AC-02 | Kiểm tra trực quan & cắt RGBA `112×112` + `export_engine.py` từng sheet 4×4 (`2.1`–`2.5`, `3.1`, `3.2`, `3.4`) | Nền `#FFFFFF`, không vòng chân, 4×4 chuyển động thật, 0 warnings | `read_file` + `cut_cafe_v2.py` (`build_animation_clips.py` + `export_engine.py`) | `2.1`–`2.5`, `3.1`, `3.2`, `3.4` ĐẠT `export_engine: pass`, 0 warnings; `3.3` & `3.5`–`3.11` dừng do `503 No capacity` |
| TC-03 | AC-03 | Kiểm tra trực quan sheet 4×2 (`4.1`, `5.1`–`5.2`, `6.1`–`6.2`) | Nhóm 4–5 nền `#FFFFFF`, nhóm 6 nền `#000000`, 8 ô sạch không chữ/lưới | Mở ảnh bằng `read_file` | Chưa chạy (`4.1` gặp `503 No capacity`) |
| TC-04 | AC-04 | Gộp ảnh đã tạo vào `cafe_v2_t101_bundle` & nạp PNG/RGBA vào `assets/cafe_v2/` | Đủ bản cây + `flat/` trong bundle và `animations/frames`, `engine_export` trong `assets/cafe_v2/` | `cut_cafe_v2.py` + `Get-ChildItem` (04/12/2026) | ĐẠT cho 12/25 mục đã sinh (4 maps + 8 nhân vật/boss) |
| TC-05 | AC-05 | Kiểm tra xử lý lỗi `HTTP 503`/`429` và tính hợp lệ hồ sơ task | Lưu đúng lỗi + điểm dừng, script kiểm tra task xanh | `python scripts/check_task_records.py` & `python scripts/check_docs_links.py` | Chạy lại sau cập nhật (04/12/2026) |
