# Đặc tả kỹ thuật — T159

## Acceptance Criteria (AC)

- **AC-01 (Logic & UI Đúng / Sai 4 ý trong Game):**
  - Khi mở câu Phần II (`true_false_4`) ở cả `live_boss_dock` và `quiz_modal`, cả 4 mệnh đề `a, b, c, d` khởi tạo ở trạng thái **`null` (chưa chọn)** — tuyệt đối không điền sẵn `[true, false, true, false]`.
  - Mỗi mệnh đề có **2 nút lựa chọn rõ ràng `Đúng` và `Sai`**; khi chưa chọn đủ 4 ý thì nút nộp báo `Chọn đủ 4 ý Đúng/Sai (X/4)` và chặn nộp nhầm; sau khi nộp hiện rõ kết quả từng ý (`Đúng ✓` / `Sai ✗ · Đáp án: ...`) và điểm thành phần (`0,10` / `0,25` / `0,50` / `1,00`), đạt `>= 3/4` ý đúng trong trận Boss vẫn gây sát thương tương ứng thay vì bị tính sai trắng.
  - Nút xoay màn hình `godot-toggle-landscape-btn` của Flutter nằm ở góc trên an toàn, không đè lên phương án hay nút `Đúng / Sai`.
- **AC-02 (Sảnh Chờ `Lobby` & Mua đồ trong Quầy Nước / Decor):**
  - Thanh góc trái trên có nút **`Sảnh Chờ · Đổi NV`** mở thẳng `lobby_modal` (chọn nhân vật, kênh học, nhập mã phòng), và thanh đỉnh trận Boss có nút **`Về Sảnh`** rõ ràng.
  - Bấm mua đồ uống / decor / khiên chuỗi cập nhật ngay trạng thái nút (`[Đang đặt trên bàn ✓]`, `[Đã sở hữu]`, hoặc `(Thiếu X Xu)`), hiện dòng xác nhận rõ ngay trong `menu_modal` + giữ nguyên toast thông báo, hiển thị trực quan ly nước & decor ngay trên bàn học ở cả `cafe-main` và `solo-study-room`, đồng bộ chuẩn với ví Android (không trừ trùng 2 lần) và Web PWA (`emitToNative` / `_godotReceiveHostState`).
- **AC-03 (Hiển thị đầy đủ NPC & Chuẩn hóa Toán/LaTeX trong thoại NPC + Đề Game):**
  - Sảnh Quán (`cafe-main`) hiển thị đầy đủ các NPC cố vấn cốt lõi có bảng tên + môn rõ nét, khôi phục lại NPC khi rời trận Boss, và có nút **`Hỏi Cố Vấn`** trên thanh dưới để mở hội thoại với cố vấn bất kỳ trong 9 môn ngay lập tức.
  - Mọi câu thoại NPC (cả trả lời online từ API lẫn fallback local & bong bóng thoại) và đề Game đều chuẩn hóa sạch LaTeX/ký hiệu Toán – Lý – Hóa (`\frac`, `\sqrt`, `\vec`, `\in` / `thuộc` → `∈`, `x0` → `x₀`, `p1/T1` → `p₁⁄T₁`, công thức hóa học, số mũ, chữ Hy Lạp), không lộ mã TeX thô.
- **AC-04 (Kiểm thử & Đóng gói đồng bộ):**
  - `scripts/build_godot_cafe.py` (`GODOT_HEADLESS_TEST_PASS`), `flutter analyze --no-pub` (`0` lỗi), `flutter test`, `vitest` + `vite build` (`apps/ios-pwa`), cập nhật container `ios-pwa` live và xuất `dist/apk/mindclock-release.apk` mới.
