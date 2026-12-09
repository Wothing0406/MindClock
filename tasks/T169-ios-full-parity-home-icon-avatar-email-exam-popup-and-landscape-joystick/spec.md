# Spec T169

## 1. Mục tiêu & Tiêu chí nghiệm thu (AC)
- **AC1 — Logo PNG chuẩn khi Thêm vào Màn hình chính iPhone & Nhận diện rõ thiết bị iOS / Android / Máy tính:**
  - Xuất bộ biểu tượng PNG sắc nét (`apple-touch-icon.png` `180x180`, `icon-192.png`, `icon-512.png`) từ logo chuẩn MindClock để Safari iPhone/iPad luôn hiển thị đúng logo khi thêm ra Màn hình chính (thay vì `.svg` bị iOS bỏ trắng).
  - Nhận diện chính xác iPhone/iPad (kể cả Safari chế độ máy tính `MacIntel + maxTouchPoints > 1`, Chrome/Edge trên iOS `CriOS`/`EdgiOS`), Điện thoại Android và Máy tính để hiển thị đúng luồng cài đặt riêng cho từng máy, không trộn lẫn hướng dẫn iOS với Android.
- **AC2 — Đồng bộ Avatar (chọn mẫu & tải ảnh riêng) + Dữ liệu cá nhân hóa từng người dùng:**
  - Lưu trực tiếp ảnh đại diện tùy chỉnh (nén gọn an toàn) + avatar mẫu + khối lớp + môn ưu tiên + mục tiêu + kế hoạch học tập vào cơ sở dữ liệu PostgreSQL trên cả `services/ios_web_api` và `services/api`, đồng bộ tức thì giữa iPhone, Android, Nhóm giữ chuỗi, Phòng học và Quán Cafe.
- **AC3 — Xác thực Email tự động trên cả App Android và Web:**
  - Tự động gửi mã xác thực 6 số ngay khi đăng ký tài khoản mới trên cả App Android (`/v1/auth/email/*`) và Web (`/api/v1/auth/email/*`), hỗ trợ gửi thư tự động đa tầng và luồng nhập mã xác thực 1 chạm mượt mà, ổn định.
- **AC4 — Hoàn thiện Báo thức iOS tương đương Android:**
  - Bổ sung đầy đủ các tính năng báo thức của Android lên iOS/Web: gợi ý giờ đi ngủ theo chu kỳ giấc ngủ 90 phút, chọn môn tự động theo Thời khóa biểu, chuông tăng dần âm lượng + tự ngắt sau 15 phút, cảnh mở màn 6–12 giây có nút bỏ qua trước câu hỏi, tạm im chuông `02:00` khi mở câu, sai lần 3 mở gợi ý 1 bước, sai lần 5 cho phép Bỏ lượt (`0 Chuỗi · 0 EXP`) hoặc dùng Vé Phá Chuông, nút nghe/thử chuông ngay.
- **AC5 — Popup Tạo Đề đầy đủ cấu trúc & Liên kết chặt Nhóm giữ chuỗi ↔ Phòng học ↔ Quán Cafe:**
  - Thêm **Popup Tạo Đề** rõ ràng (chọn Môn, Khối lớp 10/11/12, Chuyên đề cụ thể hoặc Tổng hợp, Số lượng câu chuẩn 6 / 12 / 22 / 28 câu đủ 3 phần hoặc ôn lỗi sai, chế độ Luyện tập hay Phòng thi bấm giờ) và đảm bảo máy chủ trả đủ số câu không bị tụt về 3 câu lẻ.
  - Khép kín luồng **Nhóm giữ chuỗi → Hẹn giờ học → Đến giờ cả nhóm bấm 1 nút vào chung Phòng học & Bàn Quán Cafe của nhóm** (đồng bộ mã phòng nhóm `MC-...`, trạng thái bạn đang ngồi học, chăm Mầm Sáng, Hũ kèo 20 Xu & Cứu bồ +15 Xu).
- **AC6 — Xoay ngang toàn màn hình & Joystick di chuyển mượt trên Game iOS:**
  - Mở khóa xoay ngang (`orientation: "any"`), bổ sung chế độ **Xoay ngang toàn màn hình** trên iPhone (tự xoay khung hiển thị chuẩn ngang kể cả khi iPhone khóa xoay dọc, đồng thời ánh xạ chuẩn trục chạm X/Y) kèm cần điều khiển **Joystick ảo 360° & cụm nút tương tác nhạy trên iOS** nối thẳng vào nhân vật trong Quán Cafe 2D.
- **AC7 — Tách gọn và ổn định giao diện Hồ sơ & Cài đặt:**
  - Tách riêng **Hồ sơ** (gọn gàng theo các ngăn Tổng quan · Tiến độ & Sổ lỗi · Bạn bè) khỏi **Cài đặt** (hộp thoại/trang riêng qua nút bánh răng, chia mục ngắn gọn, không văn bản dài dòng).
