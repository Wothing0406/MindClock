# Kế hoạch thực hiện — T159

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Khởi tạo `tasks/T159-fix-game-tf-choice-lobby-shop-and-npc-latex/` và xuất `[Phân tích & Mở rộng]` | Đủ AC ↔ TC | [x] |
| 2 | Sửa logic & UI Phần II Đúng/Sai (`_dock_tf_vals = [null, null, null, null]`, 2 nút `Đúng` / `Sai` tách biệt từng ý, khóa nộp khi `< 4/4`, tô đáp án chuẩn từng ý sau khi chấm, sát thương Boss theo số ý đúng) và dời vị trí `godot-toggle-landscape-btn` | Không còn pre-fill `[true, false, true, false]`, chọn/chấm chuẩn 4 ý | [x] |
| 3 | Mở rõ nút `Sảnh Chờ · #01`, sửa luồng mua đồ trong `menu_modal` (giữ toast, hiện banner kết quả trong Quầy, trạng thái `[Đang đặt trên bàn ✓]` / `(Thiếu X Xu)`, vẽ ly nước & decor ở cả `cafe-main`), khớp cầu nối `CafeGameScreen.tsx` & bỏ trừ ví đôi ở `godot_cafe_fullscreen_host.dart` | Vào Sảnh Chờ 1 chạm, mua đồ thấy ngay trên bàn & đồng bộ ví chuẩn | [x] |
| 4 | Bày trí đủ 6 NPC cố vấn/quầy nước ở `cafe-main` + khôi phục NPC sau trận Boss + nút `Cố Vấn` chọn nhanh 9 môn; nâng cấp `format_math_chem_vi` và áp dụng cho toàn bộ thoại/bong bóng NPC | NPC hiện đủ & rõ tên/môn, thoại NPC hiển thị ký hiệu Toán/Lý/Hóa chuẩn | [x] |
| 5 | Bổ sung test `test_cafe_headless.gd`, chạy `build_godot_cafe.py`, `flutter analyze` + `flutter test`, `vitest` + `vite build`, build APK Release, redeploy `ios-pwa`, cập nhật `01-hien-trang.md` & `handoff.md`, commit & push `origin/main` | 100% test PASS, APK mới & Web live cập nhật | [x] |
