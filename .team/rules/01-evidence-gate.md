# Rule 01 — Luật "Có Mắt" (Evidence Gate)

## 1. Nguyên tắc bất di bất dịch
1. **Không chạy thật = Không kết luận:** Cấm đọc code tĩnh rồi tuyên bố "giao diện ổn", "đã sửa xong", "AI chạy tốt" hay "login ổn".
2. **Cổng bằng chứng bắt buộc (Evidence Gate):** Mọi bug ghi trong `.team/qa_report.json` và mọi mục đánh dấu `[DONE]` trong `DONE.md` phải kèm ít nhất **1 bằng chứng sinh ra từ phiên chạy vừa rồi**:
   - Đường dẫn ảnh chụp thực tế trong `.team/screenshots/` (đủ desktop `1280x800` và mobile `390x844`).
   - File JSON/log đầu ra từ script kiểm chứng (`scripts/verify_ui.py`, `scripts/verify_auth.py`, `scripts/verify_ai_loop.py`, `scripts/verify_images.py` hoặc lệnh test thực tế tương đương).
   - Trích đoạn lỗi thật từ `console`, `network` (status `>= 400`), hoặc log backend FastAPI / PostgreSQL.
3. **Thiếu môi trường thì dừng, không bịa:** Nếu server chưa chạy, thiếu API key, hoặc không mở được trình duyệt/viewport Godot, ghi trạng thái `UNVERIFIED` kèm lý do cụ thể và dừng lại hỏi — không tự suy diễn kết quả pass.
4. **Đối chiếu trước và sau:** Mỗi lần sửa UI phải chụp ảnh `after_*.png` cùng kích thước khung hình với `before_*.png` và mở lại ảnh bằng mắt để xác nhận lỗi cũ đã hết và không phát sinh lỗi bố cục mới.

## 2. Phân quyền xác nhận hoàn tất
- `BUILDER` chỉ được ghi nhận kết quả tự kiểm chứng và chuyển trạng thái về `QA_EYES`.
- Chỉ `QA_EYES` (vòng 2) sau khi kiểm chứng trực tiếp mới xác nhận hết lỗi `P0/P1` để `ORCHESTRATOR` đặt `status: "completed"`.
