# Đặc tả nhiệm vụ — T210

| ID | Vấn đề | Thay đổi tối thiểu | Bằng chứng |
| --- | --- | --- | --- |
| AC-01 | `variation_table`: số `−2` đè lên đường viền đáy `r3` | Nâng `y_hi = r2 + 22`, `y_lo = r3 - 22`, nhãn cực đại `-6`, cực tiểu `+14` (cách viền đáy `8px`) | TC-01 (GPU capture `read_file`) |
| AC-02 | Solo room ngồi lệch hẳn sang trái ghế (`x=560`) | Chuyển tọa độ ngồi vào đúng ghế gỗ `Vector2(640, 384)` (và kiểm ảnh GPU thật để tinh chỉnh pixel nếu cần) | TC-02 (GPU capture `read_file`) |
| AC-03 | Thầy Kiên Toán trả *"Mình chưa có hướng dẫn phù hợp"* khi hỏi các chuyên đề Toán 12 offline | Bổ sung hướng dẫn ngắn gọn 1 câu cho `nguyên hàm`, `tích phân`, `đạo hàm`, `cực trị`, `đồng biến`/`nghịch biến`, `logarit`/`mũ`, `hình chóp`/`lăng trụ`, `tứ phân vị`, `cấp số` | TC-03 (headless) |
| AC-04 | Thiếu nút `Thoát game` trong `CafeGameScreen` & thẻ `Ưu tiên ôn ý yếu` khó hiểu trong Profile | Thêm nút **`Thoát game`** (`<= 2` từ) trên `CafeGameScreen` nối `onExitGame` về tab chính; thêm 1 dòng chú thích ngắn cho học sinh dưới tiêu đề `Ưu tiên ôn ý yếu` | TC-04 (`vitest` + `vite build`) |
