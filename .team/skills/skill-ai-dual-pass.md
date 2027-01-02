# Skill — Lõi AI hai lượt (Generator -> Verifier) & chống lặp QĐ 764

## Khi nào dùng
Khi sửa lỗi AI sai đáp án, lặp câu Boss (như Hóa), sai định dạng QĐ 764, chưa tách `CONG_NGHE_CN` / `CONG_NGHE_NN`, hoặc khi thêm dạng bài sinh bằng AI.

## Thiết kế chuẩn 4 file backend
- `backend/ai/schemas.py`: Enum môn học (tách rõ `CONG_NGHE_CN`, `CONG_NGHE_NN`), khối `10 | 11 | 12`, dạng câu `MCQ_4 | TRUE_FALSE_4 | SHORT_4CHAR`, trường `needs_image: bool`, `image_spec: dict | None`, `difficulty_level`, `topic_code`, `source_hint`.
- `backend/ai/generator.py`: Nhận `(subject, grade, week/topic, target_difficulty, excluded_hashes_or_stems)` -> sinh câu hỏi dạng structured JSON.
- `backend/ai/verifier.py`: **Gọi AI lần 2 độc lập** (không dùng chung bộ nhớ hội thoại với lượt sinh) trả về `{ "passed": bool, "error_codes": [...], "fix_instructions": "...", "corrected_answer": null | "..." }`.
- `backend/ai/verified_bank.py`: Kho câu đã kiểm chứng theo môn/khối (bám VNHSGE nếu có) dùng làm lưới an toàn khi retry hết lượt hoặc mất quota.

## Thuật toán điều phối & chống lặp
1. Băm chuẩn hóa câu hỏi (`normalize_stem` -> bỏ dấu câu thừa, khoảng trắng, hạ chữ thường -> SHA-256).
2. Lọc lịch sử 30–50 câu gần nhất của học sinh theo môn + kiểm tra độ tương đồng từ khóa để chặn câu "đổi số nhẹ nhưng cùng vỏ ý" khi chưa đến lịch ôn.
3. Gọi `generator` -> kiểm tra schema Pydantic + kiểm tra cứng độ dài trả lời ngắn (`<= 4` ký tự).
4. Gọi `verifier` -> nếu `passed == false`, nhồi `fix_instructions` ngược lại vào `generator`, tối đa **2 lần retry**.
5. Nếu vẫn lỗi -> rút câu chưa gặp gần đây từ `verified_bank` và ghi log kỹ thuật (`ai_reject_reason`).

## Cách kiểm chứng (`scripts/verify_ai_loop.py`)
- Test 1: Gọi 5 câu liên tiếp cùng môn (ít nhất test `HOA_HOC`, `CONG_NGHE_CN`, `CONG_NGHE_NN`) -> không trùng hash, không trộn nội dung CN sang NN.
- Test 2: Bơm cố tình 1 câu lỗi (trả lời ngắn `6` ký tự hoặc đề nhắc "quan sát hình vẽ" nhưng `needs_image: false`) -> `verifier` bắt buộc phải đánh trượt.
- Test 3: Ngắt thử API key -> hệ thống rơi êm về `verified_bank` với thông báo tự nhiên, không crash 500.
