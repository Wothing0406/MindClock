# Rule 04 — Chính sách hình ảnh thực tế & tải được 100%

## 1. Mặc định không gắn ảnh (`needs_image: false`)
Không phải bài học nào cũng cần hình ảnh. Cấm nhồi ảnh trang trí vô nghĩa, ảnh stock lạc đề hoặc ảnh AI sinh thừa gây rối mắt và chậm tải.
- **Mặc định `needs_image: false`** cho câu hỏi văn bản thuần, ngữ pháp, từ vựng, đại số biến đổi thuần túy, lý thuyết/khái niệm không yêu cầu quan sát trực quan.
- **Chỉ bật `needs_image: true`** khi học sinh *thật sự cần nhìn* mới giải được hoặc hiểu nhanh hơn rõ rệt (đồ thị hàm số, hình học không gian/Oxyz, mạch điện, quang hình, lực vật lý, biểu đồ Địa/Sử/Kinh tế, cấu tạo phân tử/cơ chế Sinh, bản vẽ kỹ thuật `CONG_NGHE_CN`, sơ đồ quy trình `CONG_NGHE_NN`).
- **Khóa chặt theo đúng môn (`subjectCode`):** Không bao giờ suy luận hình Vật lí (`heating_curve`, `pv_diagram`, `magnetic_loop`, `wave_circuit`) cho đề Hóa học hoặc môn khác.

## 2. Nguồn ảnh được phép (theo thứ tự ưu tiên)
1. **Render cục bộ xác định (ưu tiên số 1):** Sinh SVG hoặc PNG Matplotlib từ tham số toán/lý/mạch chuẩn, lưu vào thư mục static kèm hash nội dung. Ảnh luôn khớp số liệu đề bài và không bao giờ die link.
2. **Asset nội bộ đã xác minh:** File ảnh đặt sẵn trong repo (`assets/verified/`), được kiểm kê và có bản quyền/nguồn sạch.
3. **URL ngoài đã kiểm chứng server-side:** Backend phải xác nhận `HTTP 200`, `Content-Type: image/*` và dung lượng `> 0` trước khi trả về client.
- **Cấm tuyệt đối:** Không bao giờ cho phép AI tự bịa hoặc tự suy ra URL ảnh ngoài.

## 3. Xử lý an toàn trên Web, Flutter & Godot
- Web: Mọi thẻ `<img>` phải có `alt` rõ nghĩa, `loading="lazy"` (khi phù hợp) và handler `onError` ẩn biểu tượng ảnh vỡ, thay bằng khung mô tả gọn hoặc SVG dự phòng, đồng thời gửi log lỗi về backend để QA phát hiện.
- Godot: Kiểm tra tồn tại file/kết quả tải HTTP trước khi gán `Texture2D`; nếu lỗi phải giữ layout sạch, không làm crash scene hoặc hiện ô trống lỗi.
- Chạy `scripts/verify_images.py` sau mọi thay đổi liên quan tới media/câu hỏi có ảnh.
