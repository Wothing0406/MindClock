# Đặc tả kỹ thuật — T158

## `[Phân tích & Mở rộng]` (Theo AGENTS.md §3)

1. **Luồng dữ liệu thật:**
   - *Đốt giờ học thật khi Luyện đề:* Khi mở `DiagnosticPracticeSheet`, bộ đếm `_liveStudyTicker` (1 giây/nhịp) cộng dồn số giây làm bài thực tế `_activeStudySeconds` (tối đa `180 giây` cho mỗi câu đang mở để chặn treo máy bỏ đói màn hình). Khi học sinh trả lời câu hỏi và hoàn thành bộ đề (hoặc đóng bảng sau khi đã giải thật ít nhất 1 câu và tích lũy đủ thời gian thực), số phút học thật chưa ghi sổ (`_creditedFocusMinutesSoFar`) được ghi trực tiếp vào `GuestWorkspaceViewModel.addMindClockFocusMinutes(...)` → lưu xuống `LearningProgressLedger.focusMinutes` → hiển thị tức thì trên thanh chỉ số gọn của `MeGuestScreen`.
   - *Hình minh họa & ký hiệu LaTeX:* Chuỗi đề bài `currentQ.prompt` truyền vào `QuestionDiagramCard(kind, titleVi, promptContext)` → trích xuất các điểm tọa độ `M(1; 2; 3)`, vectơ `\vec{u}`, hoặc biểu thức hàm `y = ...` trong đề → hiển thị trực tiếp bằng chip KaTeX cùng các nhãn trục/cực trị KaTeX (`$O$`, `$x$`, `$y$`, `$z$`, `$y'$`, `$-\infty$`, `$+\infty$`, `$+A$`, `$-A$`, đỉnh chóp `$S, A, B, C$`).
2. **4 trạng thái UI:**
   - *(a) Đang tải:* Thanh đầu trang Luyện đề vẫn giữ đồng hồ sống & bộ chọn môn gọn, vùng thân hiện thẻ tải gọn không nhảy khung.
   - *(b) Chưa có dữ liệu:* Trên Profile khi `totalPracticed == 0`, thanh 4 cột hiện `0 câu · 0% · 0 phút · 0 lỗi` trên duy nhất 1 hàng mỏng (~58px) kèm 1 dòng gợi ý ngắn, không xổ danh sách trống dài dòng.
   - *(c) Lỗi / mất mạng:* Banner `Mạng yếu · Đang dùng đề trên máy` thu gọn thành 1 dải 1 dòng có nút `Thử lại`; đồng hồ đốt giờ local và KaTeX offline vẫn chạy 100%.
   - *(d) Đề dài / màn hình hẹp `320dp @ 200%` / bấm liên tục:* Đề dài có nhiều mệnh đề `a) b) c) d)` tự tách dòng thoáng; huy hiệu `A B C D` cố định bên trái không ép vỡ công thức KaTeX; thanh 4 chỉ số trên Profile tự chuyển sang lưới 2×2 gọn khi bề rộng `< 290dp` hoặc cỡ chữ `>= 1.5x` để không bao giờ tràn chữ; ghi nhận phút học có biến chốt `_creditedFocusMinutesSoFar` chống cộng trùng khi bấm liên tục.
3. **Điểm mù / Rủi ro & Cách xử lý:**
   - *Rủi ro 1 — Treo màn hình Luyện đề không làm bài để cày phút ảo:* Khóa trần `180s` mỗi câu và chỉ cộng phút học thật khi số câu đã nộp bài thực tế `_answeredQuestionsCount > 0`.
   - *Rủi ro 2 — Nhầm phân số ngày tháng / tỷ lệ câu (`1/3 câu`, `08/12`) thành phân số Toán `\frac{1}{3}`:* Chỉ chuyển `a/b` sang `\frac{a}{b}` khi đứng ngay sau dấu `=` (VD: `x = -3/5`) hoặc là toàn bộ nội dung của một phương án chọn, tuyệt đối không biến đổi khi theo sau bởi từ đơn vị đời thường (`câu`, `ý`, `ngày`, `sáng`, `người`, `vé`, `điểm`, `vững`, `lỗi`).
   - *Rủi ro 3 — Vỡ các khóa `ValueKey` và chuỗi kiểm thử hiện có (`t085`, `t133`, `t135`, `t136`, `t149`, `t151`, `t152`, `t157`):* Giữ đầy đủ các `ValueKey` và định dạng chuỗi cốt lõi (`2 câu`, `1 lỗi`, `Ưu điểm: ...`, `Lỗi cần vá: ...`, `Còn MM:SS`, `s/câu`).

## Acceptance Criteria (AC)

- **AC-01 (Profile gọn sạch):** Xóa bỏ 4 hộp thống kê xếp chồng dọc chiếm hết màn hình trên `MeGuestScreen`; thay bằng thanh chỉ số ngang gọn, thu gọn dòng chuyên đề và xóa dòng chữ môn học trùng lặp.
- **AC-02 (LaTeX chuẩn cho cả Hình, Số, Tọa độ & Ký hiệu):** `QuestionDiagramCard` hiển thị nhãn trục/đỉnh/biên độ bằng KaTeX thật + trích xuất tọa độ/công thức thật từ đề (hỗ trợ thêm hình chóp không gian `space_pyramid`); `MathFormulaText` hiển thị sắc nét tọa độ điểm `M(1; 2; 3)`, phương trình, ký hiệu hình học/vật lí (`△`, `⊥`, `∠`, `60°`, `10^{-6}`, `|v|`) và phân số đáp án.
- **AC-03 (Luyện đề thoáng dễ đọc + Đếm giờ đốt giờ thật):** Tinh gọn khu vực phía trên câu hỏi (xóa lặp tiêu đề chuyên đề, gom gọn thanh thông tin), tách huy hiệu tròn `A / B / C / D` khỏi công thức đáp án, luôn chạy đồng hồ đếm giờ học thật theo giây và cộng phút học thật vào `focusMinutes` khi làm đề.
- **AC-04 (Chất lượng & Build):** `flutter analyze --no-pub` `0` lỗi, toàn bộ test cũ + test mới `t158_clean_profile_exam_timer_and_diagram_latex_test.dart` PASS 100%, cập nhật `dist/apk/mindclock-release.apk`.
