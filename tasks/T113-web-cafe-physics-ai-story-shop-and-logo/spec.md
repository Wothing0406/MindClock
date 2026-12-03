# Đặc tả nhiệm vụ T113

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Mở `/` hoặc `/download` | Hiển thị đúng icon SVG `MindClockBrandMark` của app (tỉ lệ `512x512`, kim đồng hồ + trang sách + chấm bình minh `#F4B95F`), không còn `M★` | TC-01 |
| AC-02 | Di chuyển & spawn trên `cafe-main`, `solo-study-room`, `group-study-room`, `boss-arena` | Nhân vật & NPC đứng ngoài collider bàn/quầy/tường/trụ cổng; trượt tường mượt, hỗ trợ ngồi ghế `[F]` & bật/tắt Hitbox `[B]` | TC-02 |
| AC-03 | Chuyển phòng học hoặc Tạo Boss đấu | Hiện lớp **Loading chuyển phòng / triệu hồi Boss**, gọi `POST /v1/questions/personalized` theo môn chọn khi đã đăng nhập (và fallback biến thiên đa dạng khi chưa đăng nhập) | TC-03 |
| AC-04 | Trò chuyện NPC trong quán | Gọi `/v1/cafe/npc/dynamic-lines` + `/v1/cafe/npc/ask` đọc đúng `replyTextVi` + `followUpHintVi`, gửi `recentTurns`; offline trả lời theo từng NPC & chủ đề câu hỏi | TC-04 |
| AC-05 | Mở Cửa hàng, Lộ trình Cốt truyện, BXH & Thông báo | Mua vật phẩm (trừ Xu), dùng Buff đánh Boss/học, Bán vật phẩm (cộng 60% Xu), hiển thị 4 Chương Cốt truyện, BXH tuần, Tạo phòng học & Toast thông báo | TC-05 |
