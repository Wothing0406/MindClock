# Đặc tả
| AC | Yêu cầu | Kiểm thử |
|---|---|---|
| AC01 | Hỏi quy tắc tìm đỉnh C' của hình hộp nhận gợi ý theo quy tắc vectơ hình hộp, không nhầm sang mặt phẳng. | TC01 local + backend fallback |
| AC02 | Hỏi mặt phẳng Oxyz vẫn nhận gợi ý về mặt phẳng. Câu Oxyz khác không tự gán mặt phẳng. | TC02 |
| AC03 | Xuất lại bản Godot local, phục vụ trên cùng đường dẫn để người dùng kiểm tra. | TC03 |
Gợi ý hướng dẫn bước đầu, không tự tính tọa độ hay chấm điểm.

## Bổ sung theo phản hồi người dùng
| AC | Yêu cầu | Kiểm thử |
|---|---|---|
| AC04 | Với quy tắc hình hộp, hiển thị mũi tên bao trùm từng vectơ AC', AB, AD, AA'. | TC04 kiểm control và hình học mũi tên |
| AC05 | Phần giải thích, nút câu hỏi và hiệu ứng hiện chữ tiếp tục dùng được khi mất mạng hoặc backend fallback. | TC05 |

## Bổ sung màu chữ nút câu hỏi
| AC | Yêu cầu | Kiểm thử |
|---|---|---|
| AC06 | Ba nút câu hỏi cố vấn có chữ màu tối dễ đọc khi focus, hover và nhấn trên nền sáng. | TC06 |
| AC07 | Vẫn giữ viền focus để dùng bằng bàn phím. | TC06 |

## Bổ sung sau rà soát
| AC | Yêu cầu | Kiểm thử |
|---|---|---|
| AC08 | Fallback hình hộp không áp công thức tìm C′ cho câu hỏi tìm đỉnh khác hoặc chưa rõ. | TC07 local + backend |
| AC09 | Fallback theo đúng môn/ngữ cảnh, không chọn nhầm gợi ý chỉ do từ chung. | TC08 backend |
| AC10 | Ký hiệu vectơ trong nhiều cách viết câu trả lời hiển thị mũi tên đúng, không chỉ công thức cố định. | TC09 Godot |
| AC11 | Văn bản, phụ đề và nội dung đọc giữ cùng công thức, kể cả fallback không có âm thanh. | TC10 Godot |
| AC12 | Hướng dẫn dự phòng không bị cắt giữa từ hoặc mất nội dung do giới hạn ký tự. | TC11 backend |
