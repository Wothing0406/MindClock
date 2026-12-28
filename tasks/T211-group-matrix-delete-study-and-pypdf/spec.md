# Đặc tả — T211

| ID | Điều kiện | Hành vi | Bằng chứng |
| --- | --- | --- | --- |
| AC-01 | `DELETE /v1/matrices/{matrix_id}` | Chỉ owner hoặc trưởng nhóm của `group_id` được xóa (403 cho người khác, 404 nếu không tồn tại); xóa sạch `ExamMatrixCell` & unlink sprint liên quan | TC-01 |
| AC-02 | `pypdf` có sẵn trong `services/api/requirements.txt` và Docker `selfhost-api-1` | Đọc PDF tiếng Việt thật thay vì fallback regex thô | TC-02 |
| AC-03 | `ExamMatrixVaultPanel.tsx` | Lọc theo môn, xóa ma trận (có xác nhận), và bấm `Khởi động`/`Phá giáp` mở trực tiếp câu hỏi làm & nộp chấm thật qua `/checkpoint-submit` | TC-03 |
| AC-04 | `CommitmentGroupsModal.tsx` | Hiển thị trực tiếp khu **`Ma trận & Đề cương nhóm`** của nhóm đang xem để gửi/lọc/xóa/ôn ngay trong Học tập nhóm | TC-04 |
