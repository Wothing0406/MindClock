# Đặc tả nhiệm vụ — T135

## Tiêu chí nghiệm thu (Acceptance Criteria)

- **AC-01 (Phân Phối Chương Trình Theo Tháng Thực Tế & Nâng Khó Khi Ôn Chủ Đề Cũ):** Hệ thống tự động chọn chuyên đề theo tháng thực tế trong năm học (Tháng 11–12 hiện tại Lớp 12 trọng tâm là **Vectơ trong không gian & Hệ trục tọa độ `Oxyz`** + **Mẫu số liệu ghép nhóm**; Lớp 11 là **Quan hệ song song trong không gian & Giới hạn**; Lớp 10 là **Vectơ & Tích vô hướng**). Khi rút lại chủ đề cũ để ôn tập (như Hàm số / Tiệm cận), độ khó bắt buộc khóa từ mức **Vận dụng (`band >= 3`)** trở lên (tham số, hàm chứa căn/bậc 2 trên bậc 1, tối ưu thực tế), không còn câu nhận biết 1 phép chia đơn giản.
- **AC-02 (Đề Chuẩn Tốt Nghiệp THPT GDPT 2018 Đủ 3 Phần Rõ Chữ):** Mỗi bộ đề rèn luyện / chốt phiên hiển thị rõ chữ và chấm điểm chuẩn cả 3 phần:
  - **PHẦN I:** Trắc nghiệm 4 phương án lựa chọn (`A, B, C, D`) mức Vận dụng.
  - **PHẦN II:** Trắc nghiệm Đúng / Sai gồm đủ **4 mệnh đề `a), b), c), d)`**, chọn Đúng/Sai từng ý, chấm điểm bậc thang (`0.1 / 0.25 / 0.5 / 1.0` điểm) và chỉ rõ từng mệnh đề làm sai.
  - **PHẦN III:** Trắc nghiệm Trả lời ngắn (ô tự nhập con số đáp án, chấp nhận cả dấu `,` và `.`, không hiện phương án gợi sẵn), đối chiếu đáp số chính xác từ Solver và giải thích từng bước.
- **AC-03 (Mã Phòng Bạn Bè Vào Chung Đúng Khu Vực Đang Học):** Người chơi đang ở trong bất kỳ khu vực nào (`Sảnh Quán`, `Phòng Tập Trung`, `Thách Đấu Nhóm`) có thể bấm mở bảng **Phòng Bạn Bè**, tạo/sao chép **Mã Phòng (`MC-XXXX`)** gửi cho bạn; khi bạn bè nhập mã đó vào `CafeWorldHub`, cả hai vào chung đúng instance `room_MC-XXXX` và tự động đồng bộ sang đúng khu vực (`hostZone`) đang học để thấy nhau ngay tại bàn.
- **AC-04 (Xóa Cache Phòng Trên Client, Android WebView & Server):** Có nút **`Xóa Cache Phòng & Làm Mới`** ngay trong Game Cafe (và hỗ trợ API `POST /v1/cafe/rooms/{channel_id}/clear-cache` trên `CafeWorldHub`): dọn sạch các kết nối peer bị treo/kẹt trên server, xóa `remote_peers` bóng ma + cache đề tạm trong Godot, gọi `webView.clearCache(true)` trên Android `GodotCafePlatformView.kt` và kết nối lại phòng sạch.
