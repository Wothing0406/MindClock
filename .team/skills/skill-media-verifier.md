# Skill — Phân loại nhu cầu ảnh & sinh/kiểm tra ảnh thật

## Khi nào dùng
Khi sửa lỗi ảnh 404, ảnh rác ở bài không cần ảnh, đề nhắc "hình vẽ" nhưng thiếu ảnh, hoặc thiết kế tính năng mới có hình minh họa.

## Bảng quy tắc `needs_image` theo môn
- **Mặc định `false`:** Đọc hiểu/nghị luận Ngữ văn, từ vựng/ngữ pháp Tiếng Anh, phương trình đại số thuần, lý thuyết Sử/GDKT/Tin/Hóa/Sinh dạng khái niệm không yêu cầu đọc hình.
- **Đặt `true` + ưu tiên sinh cục bộ SVG/PNG:**
  - **Toán:** Đồ thị hàm số, bảng biến thiên, hình học phẳng/tọa độ Oxyz, biểu đồ thống kê.
  - **Vật lí:** Sơ đồ mạch điện, đồ thị dao động/nhiệt, tia sáng quang hình, giản đồ lực.
  - **Hóa học:** Công thức cấu tạo cần quan sát nhánh/vòng, sơ đồ thí nghiệm, giản đồ năng lượng (khi bài hỏi trực tiếp trên hình).
  - **Địa lí / Lịch sử:** Biểu đồ cột/tròn/miền số liệu, lược đồ có chú giải.
  - **`CONG_NGHE_CN`:** Bản vẽ kỹ thuật, hình chiếu, sơ đồ mạch 3 pha/điện tử số.
  - **`CONG_NGHE_NN`:** Sơ đồ quy trình canh tác/chăn nuôi/thủy sản thông minh khi cần đọc sơ đồ.

## Quy trình triển khai & verify
1. Khi `needs_image == true`, sinh `image_spec` (dạng JSON tham số chuẩn) rồi truyền cho `backend/media/` để vẽ SVG hoặc PNG Matplotlib lưu static kèm hash file (`static/generated/<hash>.svg|png`).
2. Nếu bắt buộc dùng URL ảnh ngoài từ nguồn hợp lệ có sẵn trong dữ liệu: server chạy kiểm tra `HEAD/GET` xác nhận `HTTP 200`, `Content-Type: image/*`, dung lượng `> 0`, cache trạng thái hợp lệ. Cấm URL do AI tự tạo.
3. Khóa cứng heuristic/suy luận sơ đồ theo `subjectCode` (tránh bài Hóa "đun nóng" bị vẽ đồ thị nhiệt Vật lí).
4. Gắn `onError` trên Web và kiểm tra null/error texture trên Flutter/Godot để không bao giờ hiện icon ảnh vỡ.
5. Chạy `scripts/verify_images.py` quét toàn bộ bản ghi DB/bank có ảnh + asset tĩnh, báo cáo số ảnh `OK / BROKEN / MISSING_WHEN_REQUIRED`.
