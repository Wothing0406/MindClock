# T170 — Phòng thi riêng đốt giờ thật, kiểm chứng đề & hình minh họa chuẩn dữ liệu, chấm điểm chính xác và sửa đăng nhập Android

- **Trạng thái:** `done`
- **Owner:** AI Agent
- **Created:** 2026-12-09
- **Roadmap Slice:** R1 / Exam Quality, Data-Bound Diagrams, Fullscreen Burn Arena & Android Auth

## Mục tiêu
1. **Chống lặp đề & kiểm chứng chặt câu hỏi AI / ngân hàng mẫu (`services/api/`):**
   - Khử trùng lặp theo dấu vân tay khái niệm/kịch bản (không sinh 2 câu cùng mô hình như "bồn chứa hình trụ + hình nón" trong cùng đề), mở rộng kho câu giải sẵn đa chương cho đề 6/12/22/28 câu.
   - Cổng kiểm chứng toán học & đối chiếu đáp án: chặn bài tối ưu thiếu ràng buộc số liệu thực, tự đối chiếu `correctIndex` / `shortAnswer.canonical` / `statements[].isTrue` khớp với lời giải từng bước.
2. **Hình minh họa chuẩn xác theo dữ liệu câu hỏi (`services/api/`, `apps/ios-pwa/`, `app/`):**
   - Xóa hoàn toàn cơ chế đoán hình theo tên chuyên đề/từ khóa lỏng (gây lỗi vẽ trục `Oxyz` vào bài bồn nước trụ-nón).
   - Chỉ sinh và hiển thị `diagramSpec` khi trích xuất được tham số thật từ đề (`cylinder_cone`, `space_oxyz` có tọa độ điểm thật, `space_pyramid` đúng đỉnh `S.ABC`/`S.ABCD`, `variation_table`, `harmonic_wave`, `bar_chart`); câu không cần hình không hiển thị khung hình thừa.
3. **Không gian phòng làm bài toàn màn hình & áp lực đốt giờ thật (`apps/ios-pwa/`):**
   - Khi bắt đầu làm bài, chuyển sang không gian phòng thi/luyện đề riêng toàn màn hình (ẩn toàn bộ thanh tab và mảng cấu hình chọn môn phía trên).
   - Thanh áp lực phòng thi: đồng hồ đếm ngược có vạch tiến độ khẩn cấp, nhịp chuẩn trên từng câu, đồng hồ đốt giờ thật tiến tới mốc nhận Xu (tự tạm dừng khi ngưng thao tác/rời màn hình) và ngăn kéo `Bảng câu` gọn gàng.
   - Sửa lỗi chấm điểm & hiển thị lời giải (`stepByStepVi` nối dòng sạch không còn dấu `.,Bước 2:`, không ép mệnh đề Đúng/Sai bỏ trống thành `Sai`, chuẩn hóa đáp số ngắn `4` / `4,0`).
4. **Sửa lỗi đăng nhập Android (`app/`):**
   - Tự động xóa URL tên miền cũ `ieltsoasis.site` lưu trong máy hoặc Remote Config cũ, bổ sung chuyển tiếp xác thực tài khoản qua Firebase Auth chính thức khi kết nối trực tiếp bị chặn và làm sạch câu thông báo tiếng Việt tự nhiên.
