# Nhật ký thực hiện — T140

- **05/12/2026 — Khởi tạo & Phân tích nguyên nhân gốc rễ:**
  1. Chứng minh qua HTTP preflight: `https://api.ieltsoasis.site/v1/cafe/npc/ask` trả `HTTP 400` khi nhận `Origin: https://cafe.mindclock.local` từ Android WebView (`GodotCafePlatformView.kt`), khiến mọi truy vấn AI từ trong game bị chặn bởi CORS.
  2. Kiểm chứng API key người dùng cấp hoạt động `HTTP 200` trực tiếp với `gemini-3-flash-preview`, `gemini-3.5-flash-lite` và `gemini-flash-lite-latest` trên `generativelanguage.googleapis.com` (chỉ lưu trong `services/api/.env` gitignored).
  3. Kiểm kê kho `data/research/raw/vnhsge`: có `406` file JSON với tổng `17.054` mục trên đủ 9 môn THPT.
- **05/12/2026 — Sửa lỗi phát hiện trong quá trình kiểm thử & kiểm tra ảnh thực tế:**
  1. Phát hiện `ExamGenerateRequest.topic_id` kiểu `str` từ chối `"topicId": null` (`HTTP 422`) và 3 lượt gọi Gemini tuần tự đôi khi mất `>35s`: đổi `topic_id: str | None`, gửi chuỗi rỗng `""` từ Godot, ưu tiên `gemini-flash-lite-latest` và song song hóa 3 slot bằng `ThreadPoolExecutor` giúp rút thời gian sinh trọn bộ đề Live Gemini xuống vài giây.
  2. Phát hiện qua ảnh `t140_06` vòng 1 có thanh cuộn ngang do nhãn `_lbl_quiz_topic` dài: bật `ScrollContainer.SCROLL_MODE_DISABLED` + `AUTOWRAP_WORD_SMART` và thêm nút `Sinh Đề Mới` ngay cạnh `Đóng` — kiểm tra vòng 2 sạch đẹp 100%.
