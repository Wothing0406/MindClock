# Rule 02 — Chuẩn UI/UX & ngôn ngữ tự nhiên cho học sinh THPT

## 1. Bảng chuyển đổi nhãn kỹ thuật -> ngôn ngữ tự nhiên
Cấm hiển thị bất kỳ thuật ngữ kỹ thuật nào dưới đây trên UI học sinh (trừ khi nằm trong chính đề bài môn Tin học hoặc Tiếng Anh):

| Cấm trên UI học sinh | Thay bằng cách nói tự nhiên |
|---|---|
| `API Error` / `HTTP 500` / `Timeout` | "Quán đang bận chút, bạn thử lại sau vài giây nhé." |
| `LLM` / `AI Prompt` / `Token` / `JSON` | Ẩn hoàn toàn; dùng "Linh đang kiểm lại đề cho chắc..." |
| `Elo` / `Shifted-Logistic` / `Adaptive Weight` | "Mức thử thách" · "Độ vững kiến thức" |
| `Fallback` / `Mock` / `Verified Bank` | "Câu hỏi ôn tập có sẵn" |
| `RAG` / `Schema` / `Debug` / `Fine-tune` | Xóa khỏi giao diện học sinh |
| `Session Expired` / `JWT 401` | "Phiên học đã tạm nghỉ, bạn đăng nhập lại nhé." |

## 2. Quy chuẩn bố cục & cảm giác bấm
- **Microcopy ngắn gọn:** Nút bấm tối đa **2–4 từ** chỉ hành động trực tiếp (VD: "Bắt đầu học", "Vào bàn học"), không gắn subtitle giải thích dài dòng dưới mỗi tiêu đề.
- **Kích thước vùng bấm:** Mọi nút, tab, ô chọn đáp án tối thiểu `36x36px` (khuyến nghị `44x44px` trên mobile) để bấm thoải mái bằng tay lẫn chuột.
- **Không trùng điều khiển:** Mỗi màn hình chỉ có **1** bộ chọn đồng hồ/thời lượng học rõ ràng; gộp các điều khiển trùng chức năng.
- **Tránh tràn khung:** Không phát sinh cuộn ngang (`overflowX = false`) trên viewport `390x844` và `1280x800`. Câu chữ dài (như đề Đúng/Sai 4 ý hoặc công thức Toán/Hóa) phải xuống dòng gọn gàng, không sinh scrollbar con trên công thức trong dòng.
- **Đủ 4 trạng thái UI:** Mọi khu vực tải dữ liệu phải xử lý đủ `loading` (nhẹ nhàng, không giật), `empty` (gợi ý hành động tiếp theo), `error` (thông báo tiếng Việt + nút thử lại) và `success`.
- **Thẩm mỹ nhất quán:** Giữ không khí ấm, rõ ràng của **Quán Học Bình Minh** (chữ dễ đọc, tương phản tốt, không nhồi thẻ thông tin rối mắt). Các thành phần như bảng phấn ghi lỗi, đồ uống tâm trạng và thẻ tổng kết ngày `9:16` phải phục vụ trải nghiệm học chứ không che mất thao tác chính.
