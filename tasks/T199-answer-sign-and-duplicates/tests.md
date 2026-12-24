# Kiểm thử
| TC | AC | Kịch bản | Kết quả |
|---|---|---|---|
| TC01 | AC01 | `-2.71 V`, `(-2,71)` và công thức chứa dấu âm | PASS pytest 24/12/2026 |
| TC02 | AC02 | Trùng văn bản, `2,71`/`2.71`, số âm và dương khác nhau | PASS pytest và Godot 4.3 |
| TC03 | AC03 | Câu trùng sau làm sạch bị API chặn 422; client chặn thêm khi hiển thị | PASS test endpoint và Godot; chưa kiểm browser |
| TC04 | AC04 | Câu hợp lệ đúng chỉ số; hết câu không cho chọn và tạm dừng nhịp boss | PASS test endpoint và Godot |
- Nhóm pytest T199/T151/T170: 13 PASS. Godot T199_SAFE_OPTIONS_PASS và NPC_GEOMETRY_REPLY_PASS. Qua API local: 12 môn × 3 câu dự phòng không có phương án trùng theo bộ kiểm; 10 câu Hóa gồm 4 câu trắc nghiệm hợp lệ; 1 câu Hóa Gemini thật (liveGeminiCount=1) hợp lệ.
- Web export từ bản dựng tạm không bật plugin editor: exit 0; đã sao lưu bản trước và cập nhật HTML/PCK local. Chưa kiểm thao tác trực tiếp trên browser.
