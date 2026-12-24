# Đặc tả
| AC | Yêu cầu | TC |
|---|---|---|
| AC01 | Quán học local gửi yêu cầu cố vấn/câu luyện tới API local qua cùng origin; không lộ key trên browser. | TC01 |
| AC02 | Khi API/Gemini không sẵn sàng, không giả báo đã kết nối; giữ đường dự phòng hiện có. | TC02 |
| AC03 | Khi có key thật, có thể kiểm tra phản hồi trực tuyến và phân biệt fallback. | TC03 |
| AC04 | Cầu nối chỉ lắng nghe localhost, không mở đường đến địa chỉ bất kỳ, không log key hoặc nội dung cá nhân. | TC04 |
Quyết định: chỉ phục vụ bản xem thử local sẵn có, không tạo web client mới hay thay đổi contract chấm điểm. Câu AI chưa duyệt chỉ để luyện không scored.