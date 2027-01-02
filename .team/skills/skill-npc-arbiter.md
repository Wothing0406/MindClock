# Skill — Phân tách trách nhiệm & Dialogue Arbiter cho 4 NPC

## Khi nào dùng
Khi sửa lỗi nhân vật nói chồng, lặp câu, nói sai vai, treo hội thoại hoặc mở rộng mạch truyện 4:59 sáng (sổ K.04, đồ uống, bảng phấn, phòng học nhóm).

## Ma trận ranh giới 4 nhân vật (Quán Học Bình Minh)
| NPC | Trách nhiệm duy nhất | Dữ liệu được phép đọc | Không được làm | Cooldown mặc định |
|---|---|---|---|---|
| **Khôi** | Đồng hồ học/nghỉ, báo thức, đồ uống tâm trạng, manh mối vòng lặp 4:59 sáng | Nhịp ngủ/học, timer, trạng thái năng lượng, cờ chapter | Không giải bài Toán/Lý/Hóa thay Linh | ~30s |
| **Linh** | Chữa đề, gợi ý từng bước Socratic, giải thích câu đã qua `verifier` | Đề + đáp án/lời giải đã kiểm chứng, môn học (`CN`/`NN` tách rõ) | Không phân tích dài lịch sử điểm hay tán gẫu kéo dài | ~10s (khi đang chữa) |
| **Minh** | Giữ sổ K.04, chỉ ra lỗ hổng kiến thức, ghi bảng phấn, mở **Boss lỗi sai** | Kết quả `adaptive_elo`, lịch lỗi sai, danh sách chủ đề yếu | Không pha chế, không giảng giải dài thay Linh | ~45s |
| **Bảo** | Cổ vũ, giữ chuỗi học (streak), điều phối phòng học nhóm, thẻ ngày `9:16` | Streak, trạng thái phòng nhóm, kết quả hoàn thành phiên | Không giảng lý thuyết nặng, không nói giọng giáo điều | ~25s |

## Kiến trúc máy trạng thái & điều phối
- **Dialogue Arbiter (1 nguồn duy nhất):** Tại bất kỳ thời điểm nào chỉ **1** nhân vật nắm quyền `ACTIVE_TURN`. Hàng đợi sự kiện sắp theo ưu tiên: `Lỗi/Cảnh báo phiên > Trả lời người dùng trực tiếp > Chữa bài (Linh) > Boss lỗi sai (Minh) > Nhịp học/Đồ uống (Khôi) > Cổ vũ (Bảo)`.
- **FSM mỗi NPC:** `IDLE -> GREETING -> ACTIVE_TURN -> COOLING_DOWN` (+ `FALLBACK_OFFLINE`).
- **Tách riêng cấu hình:** Mỗi nhân vật 1 file prompt + 1 bộ 3–5 câu thoại dự phòng offline đúng tính cách (viết ngắn, tự nhiên kiểu học sinh/chủ quán) khi AI lỗi hoặc chậm.
- **Chống lặp thoại:** Lưu 5 câu gần nhất của mỗi NPC theo phiên, tránh phát lại y nguyên liên tiếp.
