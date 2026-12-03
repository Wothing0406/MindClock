# Nhật ký thực hiện và vòng sửa T111

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-04 | Live probe `https://api.ieltsoasis.site/` trả prototype HTML cũ, `/play` & `/cafe-assets/maps/cafe-main.png` trả 404 | `api-api-1` đang dùng image cũ trước T109 và `docker-compose.yml`/`Dockerfile` chưa mount/copy `cafe_v2` và `_HERE.parents[3]` lỗi ở `/app/app/web_portal.py` | Sẽ sửa `web_portal.py`, `Dockerfile`, `docker-compose.yml` và rebuild stack | Chờ bước 4-5 | Tiến hành tuần tự theo `plan.md` |
