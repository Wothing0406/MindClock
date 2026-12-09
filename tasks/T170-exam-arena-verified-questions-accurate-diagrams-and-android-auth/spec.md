# Spec — T170

## Acceptance Criteria (AC)
- **AC1 (Không lặp đề & kiểm chứng toán học/đáp án):**
  - Đề 6, 12, 22, 28 câu không chứa 2 câu trùng văn bản hoặc trùng khuôn kịch bản thực tế (VD không lặp 2 bài bồn nước trụ-nón).
  - Câu hỏi AI thiếu dữ liệu ràng buộc tối ưu (chứa tham số tự do chưa khóa hoặc lời giải không có biểu thức đạo hàm/kết quả khớp phương án) bị loại tự động và thay bằng câu giải bằng thuật toán chính xác.
  - Đáp án chấm (`correctIndex`, `statements[].isTrue`, `shortAnswer.canonical`) được đối chiếu khớp với kết luận trong `solution.stepByStepVi` và `optionDiagnosticsVi`.
- **AC2 (Hình minh họa chuẩn dữ liệu 1-1, không dư hình sai):**
  - Bài bồn nước hình trụ + hình nón hiển thị đúng hình thiết diện trụ-nón có nhãn bán kính/chiều cao trích từ đề (`cylinder_cone`), tuyệt đối không hiển thị trục `Oxyz`.
  - Hệ trục `Oxyz` chỉ hiển thị khi đề nêu rõ `Oxyz` kèm tọa độ điểm thật từ đề (VD `M(1; 2; 3)`, `A(2; 1; 5)`).
  - Câu hỏi đại số/xác suất/nguyên hàm/đọc hiểu không cần hình thì `diagramSpec = null` và giao diện không vẽ hình thừa.
- **AC3 (Chấm điểm chính xác & trình bày lời giải chuẩn KaTeX):**
  - Lời giải từng bước hiển thị tách dòng rõ ràng từng bước, không xuất hiện dấu phẩy nối mảng `.,Bước 2:`, công thức `V_trụ`, `(1/3)πR²(6 - h)` hiển thị chuẩn Toán học.
  - Phần II Đúng/Sai giữ đúng trạng thái mệnh đề chưa chọn (`null`), không tự tính điểm cho mệnh đề bỏ trống.
  - Phần III Trả lời ngắn chấp nhận tương đương số học hợp lệ (`4`, `4,0`, `4.0`).
- **AC4 (Không gian Phòng thi riêng & áp lực Đốt giờ thật):**
  - Khi đang làm bài, toàn bộ cụm tab và bộ chọn môn/cấu hình phía trên biến mất; người học vào phòng làm bài riêng toàn màn hình với thanh áp lực thời gian, nhịp mục tiêu mỗi câu, thanh tiến trình đốt giờ thật nhận Xu, ngăn kéo `Bảng câu` và thanh điều hướng cố định phía dưới.
  - Nhãn nút bấm trên giao diện tự nhiên 100% tiếng Việt, mỗi nút tối đa 4 từ, 0 từ kỹ thuật/tên ngôn ngữ lập trình.
- **AC5 (Đăng nhập Android & đồng bộ bản dựng APK):**
  - Ứng dụng Android tự động loại bỏ cấu hình URL cũ `ieltsoasis.site` (trong `SharedPreferences` và `RemoteConfig` cũ), cho phép xác thực dự phòng qua dịch vụ tài khoản Firebase khi cần, thông báo tiếng Việt đời thường không chứa thuật ngữ kỹ thuật.
