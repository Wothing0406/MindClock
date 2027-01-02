# Skill — Shifted-Logistic Elo, học thích nghi & Pipeline JSONL

## Khi nào dùng
Khi kết nối model thích nghi với trải nghiệm thật trong MindClock hoặc xuất dữ liệu sạch phục vụ train/fine-tune LoRA ngoại tuyến.

## Tầng A — Chạy ngay theo phiên (`backend/experience_model/adaptive_elo.py`)
1. Cập nhật độ vững kiến thức theo `(user_id, subject_code, topic_code)` từ: kết quả đúng/sai, độ khó câu hỏi, thời gian làm, số lần xem gợi ý của Linh.
2. Áp dụng đường cong **Shifted-Logistic Elo** (có chặn trần/sàn, tốc độ học ổn định cho người mới ít dữ liệu) kết hợp lịch ôn lỗi sai (spaced repetition).
3. Ánh xạ **trực tiếp ra trải nghiệm nhìn thấy** (không hiện chữ "Elo" lên UI):
   - Chọn độ khó câu hỏi kế tiếp (và bỏ các câu đã quá dễ).
   - Chọn **Boss lỗi sai** do Minh triệu hồi (ưu tiên chủ đề trượt nhiều nhưng đã đến chu kỳ ôn).
   - Đổi gợi ý **đồ uống & nhịp nghỉ** do Khôi đề xuất khi user làm chậm hoặc sai dồn về khuya.
   - Đổi độ sâu **số bước gợi ý** của Linh (hổng sâu -> gợi ý nhỏ từng bước; đã vững -> gợi mở ngắn).

## Tầng B — Dữ liệu huấn luyện ngoại tuyến (`event_logger.py` + `export_dataset.py`)
1. Ghi log bản ghi đã qua `verifier` và ẩn danh dữ liệu nhạy cảm: `(subject, grade, topic, difficulty_bucket, question_stem, verified_solution, error_pattern, outcome, response_ms, hint_count)`.
2. Viết `export_dataset.py` xuất 2 file JSONL rõ ràng: `train_sft.jsonl` (sinh/giải thích câu đúng chuẩn) và `train_critic.jsonl` (cặp câu đạt/lỗi để rèn khả năng kiểm chứng).
3. Kèm README ngắn cách chạy đánh giá (eval) so sánh tỷ lệ pass `verifier` trước và sau khi fine-tune / cập nhật `Modelfile` cục bộ.
