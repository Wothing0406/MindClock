# Bàn giao
- **Trạng thái cuối:** `verifying`.
- **Đã làm:** Nút Hình hộp Oxyz gợi ý quy tắc AC' = AB + AD + AA'. Mặt phẳng giữ gợi ý pháp tuyến. Câu Oxyz chung không tự gán mặt phẳng.
- **File/code:** `game_godot/scripts/cafe_main_controller.gd`, `services/api/app/services/npc_dialogue_enhancer.py`, test tại `game_godot/tests/test_npc_geometry_reply.gd` và `services/api/tests/test_npc_geometry_guidance.py`.
- **Test:** Godot headless kiểm nút UI/fallback HTTP 501/đối chứng PASS; 3 test backend fallback PASS, test font T196 PASS. Export web exit 0, HTTP PCK 200.
- **Giới hạn:** Chưa kiểm browser do công cụ browser không khả dụng; backend AI thực tế chưa test. Local chạy Quán học độc lập, không kết nối backend, thiếu audio. Suite tổng T196 còn lỗi audio nguồn.
- **Điểm tiếp tục chính xác:** Tải lại `http://127.0.0.1:8765/index.html`, hỏi Thầy Kiên bằng nút Hình hộp Oxyz; kiểm luồng AI thật và triển khai khi VPS/tài nguyên T196 sẵn sàng.
- **Git:** Nhánh làm việc `codex/fix-cafe-chemistry-font`; ghi nhận này trước yêu cầu đẩy lên `Long`.

- **Bổ sung vectơ:** Hộp thoại vẽ mũi tên trên từng ký hiệu AC', AB, AD, AA' bằng control Godot. Phần công thức chỉ hiện với phản hồi quy tắc hình hộp tương ứng và được ẩn khi đổi câu. Test Godot headless và export local đạt; browser chưa kiểm trực quan.

- **Sửa hiển thị mũi tên lần hai:** Ảnh người dùng cho thấy custom draw không hiện. Đổi sang SVG trong TextureRect và chuyển công thức lên gần lời thoại. Đã kiểm tra trực quan bằng render Godot OpenGL tại vector-render-test.png trong workspace visualizations; export local mới HTTP 200. Chưa xác minh browser hay triển khai web thật.

- **Màu chữ nút:** Ba nút hỏi cố vấn dùng màu tối ở trạng thái focus và hover+pressed. Godot headless PASS, render OpenGL xác nhận nút Mặt phẳng Oxyz vẫn có viền focus và đọc rõ. Local đã xuất lại, PCK HTTP 200.

## Tiếp tục sau rà soát mục 2–6 — 23/12/2026
- **Trạng thái:** `verifying`. Đã sửa fallback theo đỉnh/môn; không cắt câu; hỗ trợ vectơ thông dụng; giữ lời thoại, phụ đề, TTS cùng nội dung; vượt giới hạn TTS thì dùng fallback local. Đã cập nhật contract trong `docs/02-engineering/06-ai-va-cham-bai.md`.
- **Kiểm thực:** 20 test logic backend PASS khi gọi trực tiếp Python 3.12; Godot 4.3 geometry + font PASS; kiểm hồ sơ và link PASS; export web exit 0 và local HTTP 200. Godot vẫn báo lỗi certificate store và plugin editor sẵn có khi export.
- **Còn thiếu:** Chưa chạy test tích hợp API vì thiếu FastAPI/SQLAlchemy/pytest; chưa xác minh Gemini, âm thanh và browser thật. Bộ dựng chưa bao phủ mọi công thức vectơ phức tạp; giữ nguyên văn thay vì dựng đẳng thức sai. Bản xem thử độc lập không nối backend và thiếu BGM; suite tổng T196 còn fail audio. Chưa triển khai live.
- **Điểm tiếp tục:** Cài môi trường dependencies theo `services/api/requirements.txt`, chạy test API T149 và các test NPC; kiểm giọng đọc khách/đăng nhập, câu dài và vectơ trên browser/Android; khôi phục audio nguồn T196 trước khi xác minh full suite và phát hành.
- **Git:** Đã đẩy mã `a98becaabe5523086bfb89b57f3c7fef35910fee` lên `origin/Long` và xác minh SHA từ remote; chưa đạt đủ cổng kiểm thử và triển khai, vẫn giữ trạng thái `verifying`.

- 23/12/2026: Sau khi cập nhật bản mới, `scripts/check_docs_links.py` báo lỗi tại các tệp trong `.agents/skills/` có sẵn từ Git; chưa xử lý các tệp ngoài phạm vi. `check_task_records.py` PASS.
