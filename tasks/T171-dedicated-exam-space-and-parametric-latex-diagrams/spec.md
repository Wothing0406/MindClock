# Spec — T171

## Acceptance Criteria (AC)
- **AC1 (Không gian Phòng làm đề riêng khi bấm Tạo đề — Web & Android):**
  - Trên Web/iPhone PWA: bấm `Tạo đề ngay` / `Bắt đầu làm đề` mở ngay Phòng làm đề toàn màn hình gắn trực tiếp vào `document.body` (`createPortal`), thoát hoàn toàn khỏi khung modal/card bên ngoài và ẩn 100% mảng setup chọn môn.
  - Trên Android: từ nút Luyện đề mở bảng Cấu hình tạo đề → bấm `Tạo đề ngay` đẩy sang trang `Scaffold` Phòng làm đề toàn màn hình riêng biệt, ẩn hoàn toàn thanh chip môn học/số câu, có thanh Áp lực thời gian + Đốt giờ thật + ngăn kéo `Bảng câu`.
- **AC2 (Hình tự sinh chuẩn LaTeX khớp đúng giả thiết & phương trình của đề):**
  - Toàn bộ ký hiệu toán học trên hình ở cả Web và Android hiển thị bằng LaTeX (KaTeX / `Math.tex`), không dùng nhãn chữ thô lệch định dạng.
  - Bài hàm phân thức $y = \frac{ax+b}{cx+d}$ có tiệm cận vẽ đúng 2 nhánh hypebol kèm đường tiệm cận đứng `$x = x_0$` và ngang `$y = y_0$` của chính hàm đó; bài đa thức vẽ đúng đường cong đa thức của đề.
  - Bài hình chóp có `$SA \perp$` đáy dựng đỉnh `$S$` thẳng đứng trên `$A$` kèm góc vuông tại `$A$` và đúng số đỉnh đáy (`S.ABC` vs `S.ABCD`); bài mặt cầu `Oxyz` hiển thị đúng tâm `$I$` và bán kính `$R$`; bài trụ-nón hiển thị đúng nhãn LaTeX `$r, h, S$`.
  - Câu hỏi không cần hình trả `null`, tuyệt đối không sinh hình lệch đề.
- **AC3 (Quy chuẩn ngôn ngữ giao diện):**
  - 100% tiếng Việt tự nhiên, 0 từ kỹ thuật/tên ngôn ngữ lập trình, các nút hành động Web tối đa 4 từ.
