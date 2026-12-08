# T159 — Sửa Logic Đúng / Sai 4 Ý Trong Game (2 Nút Đúng/Sai Chưa Chọn Sẵn + Hiện Đáp Án Từng Ý), Làm Rõ Sảnh Chờ (Lobby) & Luồng Mua Đồ + Hiển Thị Đầy Đủ NPC Chuẩn Ký Hiệu Toán/LaTeX

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Sửa triệt để logic & giao diện Phần II Đúng / Sai 4 ý (`live_boss_dock` & `quiz_modal`):**
     - Bỏ khởi tạo cứng `_dock_tf_vals = [true, false, true, false]`; khởi tạo `[null, null, null, null]` (chưa chọn sẵn bất kỳ ý nào).
     - Mỗi mệnh đề `a), b), c), d)` có **2 nút lựa chọn tách biệt `Đúng` và `Sai`**, khóa nút nộp khi chưa chọn đủ 4/4 ý (`Chọn đủ 4 ý Đúng / Sai (X/4 đã chọn)`), sau khi nộp tô màu kết quả và hiện rõ đáp án chuẩn từng ý `a, b, c, d`; tính sát thương Boss công bằng khi đạt `>= 3/4` ý đúng và dời nút nổi `Thu gọn / Xoay ngang` của Flutter lên góc trên bên phải.
  2. **Làm rõ Sảnh Chờ (`Lobby`) & sửa luồng Mua đồ có phản hồi rõ ràng + đồng bộ ví chuẩn:**
     - Hiển thị rõ nút **`Sảnh Chờ · #01 (1/24)`** góc trái trên và nút **`Về Sảnh`** ngay trên thanh đỉnh khi đấu Boss.
     - Sửa lỗi `_close_all_modals()` xóa mất `toast_panel` ngay khi vừa mua đồ uống; bổ sung dòng xác nhận & báo số dư trực tiếp trong `menu_modal`, gắn nhãn `[Đang đặt trên bàn ✓]` / `[Đã mua · Bấm đặt]` / `(Thiếu X Xu)` trên từng món nước & decor, đặt ly nước & decor ngay tại bàn `cafe-main` (Sảnh Quán) lẫn `solo-study-room`, lưu bền `served_drink_id` và khớp đúng tên hàm cầu nối Web (`emitToNative` / `_godotReceiveHostState`) + bỏ trừ ví trùng 2 lần trên Android.
  3. **Hiển thị đầy đủ dàn NPC Cố vấn các môn & chuẩn hóa Toán/LaTeX cho thoại NPC + đề Game:**
     - Bày trí đầy đủ 6 NPC cố vấn/quầy nước ngay tại `cafe-main` (Minh Barista, Thầy Kiên Toán, Anh Hải Lý, Chị Trang Hóa, Ms Vy Anh, Linh Bạn Học), khôi phục NPC đầy đủ sau khi kết thúc trận Boss và bổ sung nút **"Cố Vấn"** 1 chạm trên thanh dưới kèm dải chọn đủ 9 môn trong khung hội thoại.
     - Đưa toàn bộ thoại NPC (`_start_vietsub_line`, `show_ambient_bubble`, gợi ý hỏi nhanh) và đề Game qua bộ chuẩn hóa Toán – Lý – Hóa nâng cấp (`x thuộc` → `x ∈`, `\in`, `\subset`, `\cup`, `\cap`, `x0;y0;z0` → `x₀; y₀; z₀`, `p1/T1` → `p₁⁄T₁`, `H+` → `H⁺`, phân số, căn thức, chỉ số hóa học, chữ Hy Lạp).
- **Nguồn yêu cầu:** Yêu cầu trực tiếp + ảnh chụp màn hình `live_boss_dock` của người dùng ngày `2026-12-08`.
- **Liên quan:** `T139`, `T147`, `T156`, `T158`.

## Cổng trước coding

- [x] Đã phân tích ảnh chụp màn hình `live_boss_dock` của người dùng và đọc `cafe_main_controller.gd`, `cafe_state.gd`, `npc_actor.gd`, `godot_cafe_fullscreen_host.dart`, `CafeGameScreen.tsx`.
- [x] Đã xuất `[Phân tích & Mở rộng]` (Luồng dữ liệu thật, 4 trạng thái UI, Điểm mù/Rủi ro).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả thực tế, ngày/môi trường.
- [x] Docs chuẩn (`docs/00-start/01-hien-trang.md`) cập nhật & `check_task_records.py` PASS.
- [x] `handoff.md` ghi SHA đã push lên `origin/main`.
