# Bàn giao nhiệm vụ T104

- **Trạng thái cuối:** `blocked` (đã hoàn thành **`12/25` mục** + cắt RGBA `112×112` + `export_engine` + nạp vào `assets/cafe_v2/` và `cafe_v2_t101_bundle`; tạm dừng tại `3.3 ms-vy-anh` / `3.5`–`6.2` do `HTTP 503 No capacity available for model gemini-3.1-flash-image on the server`).
- **Đã làm:**
  - Sinh và kiểm tra trực quan đạt **9 ảnh mới** nối tiếp từ `1.4`: `1.4 challenge-sanctuary`, `2.1 an-nhien` (bỏ vòng tròn dưới chân, đủ 4×4 động), `2.2 minh-barista`, `2.3 boss-dao-ham`, `2.4 boss-ngu-phap`, `2.5 boss-phan-ung`, `3.1 thay-kien-toan`, `3.2 ong-hoa-ngu-van`, `3.4 anh-hai-ly`.
  - Đồng bộ gộp tất cả vào `C:\Users\QuangDev\.gemini\antigravity\brain\4b2d6f3f-b3b3-4983-bdb6-893e5be6b699\cafe_v2_t101_bundle\` (`flat/` + cấu trúc cây).
  - Chạy `cut_cafe_v2.py` (flood-fill `#FFFFFF` giữ chi tiết mắt/áo, lọc lỗ trắng kín & bụi mép ô) + `build_animation_clips.py` + `export_engine.py` tạo `frames_src/`, `approved/master_rgba.png`, `animations/`, `engine_export/` cho 8 nhân vật/boss và PNG nguồn cho 4 maps vào `assets/cafe_v2/` + cập nhật `assets/cafe_v2/manifest.json`.
- **File/code/docs thay đổi:**
  - `assets/cafe_v2/maps/{solo-study-room,group-study-room,boss-arena,challenge-sanctuary}/source/concept-layout.png`
  - `assets/cafe_v2/characters/{an-nhien,minh-barista,boss-dao-ham,boss-ngu-phap,boss-phan-ung,thay-kien-toan,ong-hoa-ngu-van,anh-hai-ly}/{source,approved,frames_src,animations,engine_export}/*`
  - `assets/cafe_v2/manifest.json`, `tasks/T104-cafe-v2-asset-pack-generation/*`.
- **Test đã chạy:**
  - Kiểm tra trực quan bằng `read_file` ảnh gốc & `animations/contact-sheet.png` cho toàn bộ 8 nhân vật/boss vừa cắt + 4 maps.
  - `export_engine.py`: `status: pass`, `0 warnings` trên tất cả nhân vật/boss đã cắt.
- **Test chưa chạy/giới hạn:** `3.3 ms-vy-anh`, `3.5`–`3.11` (8 NPC), `4.1`, `5.1`–`5.2`, `6.1`–`6.2` gặp `HTTP 503 No capacity`.
- **Điểm tiếp tục chính xác:** Mở [plan.md](plan.md), sinh tuần tự **mỗi lượt 1 ảnh** bắt đầu từ **`3.3 ms-vy-anh`** → `3.5 chi-trang-hoa` → `3.6 anh-nam-sinh` → `3.7 bac-minh-su` → `3.8 co-ha-dia` → `3.9 coach-an-dgnl` → `3.10 khoi-chuyen-sinh` → `3.11 bao-thach-thuc`, rồi dùng `cut_cafe_v2.py char` cho từng nhân vật và `cut_cafe_v2.py grid` cho `4.1`, `5.1`–`5.2`, `6.1`–`6.2`.
- **Git:** Chưa commit `assets/cafe_v2/` & `T104` vì vẫn đang WIP chờ hoàn tất nốt asset và quyền đóng gói release.
