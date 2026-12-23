# Nhật ký
- 23/12/2026: Tái hiện sai: từ khóa Oxyz của hình hộp được phân loại thành mặt phẳng trong cả local và backend.
- Điều chỉnh local theo dạng hình hộp và mặt phẳng, tránh gán Oxyz chung là mặt phẳng. Backend fallback nhận diện câu tìm đỉnh hình hộp và bỏ từ khóa Oxyz chung khỏi nhóm mặt phẳng.
- Kiểm UI starter button, nhánh HTTP lỗi, các trường hợp đối chứng và backend fallback. Xuất lại PCK local.
- Chưa triển khai web thật. Nhánh hiện tại còn sửa đổi T196 chưa commit, hai task cùng sửa cafe_main_controller.gd.

- 23/12/2026: Người dùng chỉ ra công thức thiếu dấu vectơ. Bổ sung control vẽ mũi tên bao trùm từng nhãn, kiểm hành vi sau khi hiện đủ, khi đổi câu và lỗi HTTP. Xuất lại Godot web local.

- 23/12/2026: Người dùng cung cấp ảnh cho thấy mũi tên custom draw không xuất hiện dù test cấu trúc trước đó đạt. Thay bằng TextureRect SVG trong VBoxContainer, đặt công thức sát dưới lời thoại. Kiểm texture thực, vị trí và kích thước mũi tên trong test, chụp render Godot OpenGL và xác nhận thấy 4 mũi tên.

- 23/12/2026: Nút câu hỏi chữ trắng khi focus vì thiếu font_focus_color và font_hover_pressed_color. Test tái hiện sai, sau sửa test Godot và render focus đạt. Giữ style focus mặc định.

- 23/12/2026: Theo duyệt mục 2–6, fallback phân biệt môn và không tự gán mọi đỉnh hình hộp là C′; tránh các trùng từ khóa đã tái hiện. Bỏ cắt câu trả lời/gợi ý, tạo mốc phụ đề theo toàn văn; câu vượt giới hạn TTS khách 280 hoặc đăng nhập 800 ký tự chuyển sang fallback local thay vì WAV cắt cụt. Godot giữ toàn văn lời thoại, tách gợi ý và vẽ vectơ thông dụng; không dựng đẳng thức rút cụt khi gặp toán tử/hệ số chưa hỗ trợ. Bổ sung test theo AC08–AC12.
