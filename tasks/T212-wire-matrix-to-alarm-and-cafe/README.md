# T212 — Áp dụng Ma trận & Đề cương vào Báo thức sáng và Quán Cafe

- **Trạng thái:** `done`
- **Ngày tạo:** 2026-12-28
- **Phụ trách:** MindClock Agent

## Mục tiêu
Nối dữ liệu `ExamMatrix` / `ExamMatrixCell` đã xác nhận (`active`) từ kho Cá nhân và Nhóm vào:
1. **Báo thức sáng (`services/ios_web_api`)**: ưu tiên chọn câu hỏi theo các ô kiến thức còn giáp của ma trận đang kích hoạt, vẫn giữ fallback an toàn khi không có ma trận / thiếu câu / offline.
2. **Quán Cafe (`game_godot` + `apps/ios-pwa`)**: tự động truyền và đồng bộ ma trận đang bật vào phiên học Solo, kiểm tra đột xuất, luyện nhanh và Đấu Boss (gửi `matrixId` + `topicId` tới `/v1/exams/generate` vốn đã hỗ trợ `matrix_id`, kèm ưu tiên chủ đề cho bộ đề `TOAN` offline).
3. **Hiển thị rõ cho học sinh**: nhãn gọn `"Theo ma trận: ..."` trên màn Báo thức sáng, thanh môn phòng Solo và tiêu đề câu hỏi trong Quán Cafe.
