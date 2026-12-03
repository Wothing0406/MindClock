# Worklog T119

- **2026-12-04:**
  - Kiểm kê toàn bộ `app/assets/cafe_v2/` & `assets/cafe_v2/`: giữ nguyên 16 item cũ (`39KB–71KB`), 5 map và 11 character thật; xác định đúng phần thiếu là Khung UI / Menu Order (`ui/`), 16 item Menu Order Cafe & Đấu trường, và 6 Huy hiệu Hồ sơ (`313B–349B`).
  - Dùng `image-generator` sinh 4 sheet pixel-art 16-bit SNES gốc nền `#FFFFFF`, sau đó viết `scripts/slice_t119_cafe_assets.py` (NumPy/Pillow flood-fill biên, lọc bụi `<=16px`, giữ nguyên chi tiết sáng bên trong icon). Kết quả xuất 26 PNG RGBA mới (`min size: 31224 bytes`).
  - Khi chạy `t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`, phát hiện assertion cũ `items == 16` → cập nhật thành `items == 32`, `badges == 6`, `ui == 4` và ép kiểm tra mỗi file `> 2000` bytes.
  - Khi verify live qua `https://api.ieltsoasis.site`, phát hiện Cloudflare cache badge cũ (`tan_binh.png` trả `313B` dù origin trả `45967B`) → bổ sung `?v=t119` cho tất cả URL `/cafe-assets/badges/*.png` trong `index.html` & `portal.js`, rebuild Docker và verify lại toàn bộ 27 URL đều trả `200 OK` và `> 2KB`.
