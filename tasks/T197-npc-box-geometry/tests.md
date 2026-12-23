# Kiểm thử
Các ca bổ sung 23/12/2026: TC07 kiểm C′/B′/đỉnh chưa rõ; TC08 kiểm câu Toán bảng biến thiên và Lý từ thông; TC09 kiểm vectơ LaTeX và diễn đạt khác; TC10 kiểm lời thoại/phụ đề/audio/fallback; TC11 kiểm nội dung dài không bị cắt.

| TC | AC | Kết quả 23/12/2026 |
|---|---|---|
| TC07–TC08, TC11 | AC08–09, AC12 | 20 test logic Python 3.12 PASS (chạy trực tiếp hàm test, không có pytest). Gồm nhầm đỉnh, giao thoa môn, SQL/bảng, tích phân, toàn câu và biên 280/281, 800/801 ký tự. |
| TC09–TC10 | AC10–11 | Godot 4.3 headless `test_npc_geometry_reply.gd` PASS: vectơ chữ/LaTeX thông dụng, tránh đẳng thức bị cắt, giữ text và kiểm nhánh bridge khi không có WAV. Không chứng minh âm thanh thật/browser hay mọi biểu thức. |
| Font | T196 | Godot 4.3 headless `test_npc_chemistry_font.gd` PASS. |
| Export | AC03 | Godot Web export exit 0; local `http://127.0.0.1:8765/index.html` HTTP 200. Import/export vẫn báo lỗi plugin editor godot_ai và certificate store; bản local thiếu BGM. |
| Integration | AC09–11 | Chưa chạy test route API đã cập nhật vì môi trường thiếu FastAPI, SQLAlchemy và pytest; chưa kiểm Gemini/TTS thật. |
| Docs | Hồ sơ | `check_docs_links.py` và `check_task_records.py` PASS. |
| TC | AC | Kịch bản | Kết quả |
|---|---|---|---|
| TC01 | AC01 | Godot headless `test_npc_geometry_reply.gd`: bấm nút thật, gọi fallback khi HTTP 501. | PASS `NPC_GEOMETRY_REPLY_PASS` 23/12/2026; trước sửa tái hiện câu trả lời pháp tuyến. |
| TC01b | AC01 | Ba hàm kiểm thử backend `test_npc_geometry_guidance.py` chạy bằng Python 3.12 trực tiếp. | 3 PASS; trước sửa 2 FAIL. Không có pytest trong môi trường bundled. |
| TC02 | AC02 | Godot và backend kiểm câu hỏi mặt phẳng và câu hỏi điểm Oxyz chung. | PASS trong hai nhóm test trên. |
| TC03 | AC03 | Godot 4.3 `--export-release Web build/web/index.html`; HTTP HEAD tại local. | Exit 0; PCK HTTP 200. Chưa kiểm trực quan browser, công cụ browser local không khả dụng. |
| T196 | Font | `test_npc_chemistry_font.gd` | PASS `NPC_CHEMISTRY_FONT_PASS`. |
- Godot báo không đọc được root certificate store ở chế độ headless; hai bài test thoát 0.
- Chưa kiểm backend live/Gemini; phản hồi do AI sinh có thể khác fallback.
| TC04 | AC04 | Godot headless kiểm bốn control vectơ, nội dung nhãn và chiều rộng mũi tên. | PASS NPC_GEOMETRY_REPLY_PASS, 23/12/2026. |
| TC05 | AC05 | Nhấn nút hình hộp, đổi sang câu khác, fallback HTTP 501. | PASS NPC_GEOMETRY_REPLY_PASS, 23/12/2026. |

- Godot web export exit 0, local PCK HTTP 200 sau cập nhật. Chưa kiểm tra trực quan trên trình duyệt.

- TC04 bổ sung 23/12/2026: test kiểm texture có pixel mũi tên, nằm trên nhãn và phủ chiều rộng nhãn. Chạy Godot OpenGL 3.3, kiểm ảnh chụp thực tế thấy bốn mũi tên. Bản web local xuất lại exit 0, PCK trả HTTP 200.
| TC06 | AC06–AC07 | Đưa focus vào các nút, kiểm màu chữ focus, hover+pressed và viền focus. | PASS Godot 4.3 headless và render OpenGL 23/12/2026. Trước sửa FAIL font_focus_color. |

- Render OpenGL cho thấy nút Mặt phẳng Oxyz được focus, chữ tối trên nền sáng và viền focus còn rõ. Export local exit 0, HTTP PCK 200.
