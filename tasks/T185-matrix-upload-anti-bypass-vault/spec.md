# Đặc tả T185 — Upload Đề Cương / Ma Trận & Chống Bypass

## Mục tiêu & Bất biến Logic
- Cho phép tải lên 4 nguồn: **PDF / DOCX / Ảnh / Văn bản** (giới hạn `<= 5 MB`, `<= 25.000` ký tự) để trích xuất **khung dạng bài, tỷ trọng điểm, độ khó (`easy|medium|hard`)** — **không chép nguyên văn câu hỏi gốc**.
- **Chống bypass 4 lớp:**
  1. Kiểm MIME/kích thước/dọn text thô.
  2. **Khóa `gradeLevel` + `subjectCode`** (đủ 12 môn, tách `CONG_NGHE_CN` & `CONG_NGHE_NN`) trước khi bóc; từ chối `422 MATRIX_SUBJECT_MISMATCH` nếu nội dung khớp môn khác mạnh hơn.
  3. Từ chối `422 MATRIX_OUT_OF_SCOPE` nếu nội dung là tài liệu rác, hóa đơn, meme, không có tín hiệu học thuật. Cô lập mọi chữ upload trong `<untrusted_upload>` để chặn prompt injection.
  4. Bắt buộc học sinh **tick xác nhận** các ô `matched|needs_review` trước khi chuyển trạng thái `active` hoặc gửi cho nhóm.
- **Kho lưu trữ 3 tầng:** `personal` (chỉ chủ sở hữu), `group` (ràng buộc **cùng khối & cùng tổ hợp** `track_key`, chỉ trưởng nhóm/người tạo được sửa/gỡ), `community_template` (chỉ khung chủ đề + tỷ trọng, **không file gốc/thông tin riêng**).
- **Dọn tài liệu cũ:** `POST /v1/matrices/{id}/archive-and-clean` xóa văn bản/tài liệu nguồn thô nhưng **giữ nguyên điểm số & dấu vết lỗi sai**.

## Acceptance Criteria
- **AC-1:** Upload lệch môn / ngoài lề / prompt injection đều bị chặn sạch với mã lỗi rõ ràng tiếng Việt.
- **AC-2:** Bóc thành công đề cương hợp lệ và bắt buộc xác nhận trước khi kích hoạt.
- **AC-3:** Phân quyền `personal` vs `group` vs `community_template` pass test A/B (403 khi sai owner/khác tổ hợp).
- **AC-4:** `archive-and-clean` xóa sạch dữ liệu nguồn thô mà không làm mất lịch sử học tập.
