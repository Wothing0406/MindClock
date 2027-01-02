# Rule 03 — Lõi AI "AI truy vấn lại AI", chuẩn QĐ 764 & Model 2 tầng

## 1. Phạm vi môn học & định dạng đề thi
- Hỗ trợ toàn bộ môn THPT cho **khối 10, 11, 12**, tự động thích ứng lộ trình theo tuần và năm học (ưu tiên đối chiếu kho mẫu VNHSGE khi đã có trong repo).
- **Bắt buộc tách riêng môn Công nghệ** xuyên suốt DB, enum, API, UI và prompt:
  - `CONG_NGHE_CN` (Công nghệ Công nghiệp)
  - `CONG_NGHE_NN` (Công nghệ Nông nghiệp)
- Mọi đề luyện và câu hỏi sinh mới tuân theo cấu trúc 3 phần **QĐ 764/QĐ-BGDĐT**:
  - **Phần I:** Trắc nghiệm 4 chọn 1 (`A, B, C, D`), duy nhất 1 đáp án đúng.
  - **Phần II:** Đúng/Sai gồm đúng 4 ý nhỏ `a, b, c, d` tăng dần độ khó (khi làm sai không lộ trực tiếp chữ cái ý sai).
  - **Phần III:** Trả lời ngắn — đáp án chuẩn hóa **tối đa 4 ký tự** (bao gồm dấu trừ hoặc dấu phẩy/chấm thập phân theo quy định bài).

## 2. Chống lặp câu hỏi & kiểm soát độ khó
- Lưu lịch sử câu hỏi đã gặp theo `(user_id, subject_code, topic_code, question_hash, normalized_stem)`.
- Trước khi giao câu hỏi (đặc biệt trong **Boss Arena** các môn như Hóa, Lý, Toán), loại bỏ câu trùng hoàn toàn hoặc gần giống trong cửa sổ 30–50 câu gần nhất của học sinh đó.
- Tự động loại bỏ hoặc nâng bậc các câu **quá dễ** so với trình độ hiện tại của người dùng thay vì lặp lại gây nhàm chán.

## 3. Luồng bắt buộc: AI truy vấn lại AI (Dual-Pass)
Mọi nội dung sinh động mới phải đi qua 2 lần gọi độc lập:
1. **`generator.py` (Lần gọi 1):** Sinh câu hỏi, đáp án, giải thích từng bước, độ khó ước lượng và cờ `needs_image` theo Pydantic schema nghiêm ngặt.
2. **`verifier.py` (Lần gọi 2 — vai giám khảo độc lập):** Truy vấn ngược lại để chấm 6 tiêu chí:
   - (a) Đúng kiến thức học thuật và đáp án là duy nhất.
   - (b) Đúng định dạng QĐ 764 (đặc biệt câu trả lời ngắn `<= 4` ký tự).
   - (c) Đúng môn/khối và đúng nhánh `CONG_NGHE_CN` vs `CONG_NGHE_NN`.
   - (d) Không trùng ý/lặp cấu trúc với danh sách câu vừa học.
   - (e) Câu chữ tiếng Việt tự nhiên, không sượng/máy móc.
   - (f) Trung thực về `needs_image` (đề có nhắc "hình vẽ/đồ thị/sơ đồ/mạch điện" mà thiếu ảnh thì **đánh rớt ngay**).
3. **Cơ chế sửa & dự phòng:** Nếu `verifier` từ chối, gửi danh sách lỗi cụ thể cho `generator` sửa lại tối đa **2 lần**. Sau 2 lần vẫn trượt hoặc lỗi mạng/quota, lấy câu hỏi từ `verified_bank` và ghi log server (không đẩy câu hỏng lên màn hình học sinh).

## 4. Quy tắc Model học thích nghi & dữ liệu huấn luyện (2 tầng thật)
- **Tầng A — Chạy trực tiếp theo phiên (`adaptive_elo.py`):** Dùng **Shifted-Logistic Elo** theo `(user_id, subject_code, topic_code)` kết hợp lịch ôn lỗi sai (spaced repetition), thời gian trả lời, số lần mở gợi ý và khung giờ ngủ–học. Kết quả tác động trực tiếp lên: độ khó câu kế tiếp, Boss lỗi sai xuất hiện, đồ uống/không khí quán và lời khuyên NPC.
- **Tầng B — Chuẩn bị huấn luyện ngoại tuyến (`event_logger.py` + `export_dataset.py`):** Lưu dữ liệu tương tác sạch đã qua `verifier` vào DB, xuất file JSONL chuẩn để phục vụ train/fine-tune LoRA (hoặc cập nhật `Modelfile`/few-shot cho model cục bộ) kèm script benchmark trước/sau. **Cấm dựng nút "AI tự train realtime"** nếu backend không thực sự thực hiện việc train.
