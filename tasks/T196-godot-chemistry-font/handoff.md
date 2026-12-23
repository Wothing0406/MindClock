# Bàn giao
- **Trạng thái cuối:** `verifying`.
- **Đã làm:** Thêm font DejaVu Sans cùng license, gắn fallback vào font giao diện Roboto và thêm test trực tiếp trên label cố vấn. PCK web cấu hình no-cache để trình duyệt xác thực phiên bản mới.
- **Test đã chạy:** Godot 4.3 font test PASS; fontTools xác nhận công thức trong ảnh đủ glyph; xuất web exit 0 và xác nhận PCK chứa font.
- **Test chưa đạt/giới hạn:** Suite Godot tổng dừng ở T152 do thiếu `assets/cafe_v2/audio/bgm/lofi_cafe_loop.wav`. Import/export có lỗi plugin editor godot_ai và lỗi certificate store cục bộ. Chưa kiểm browser do công cụ browser local không khả dụng; chưa xác minh Nginx.
- **Triển khai:** Chưa triển khai. Kết nối SSH tới máy chủ bị timeout; Tailscale không liệt kê máy chủ. Không thay bản web đang chạy bằng bản export thiếu audio.
- **Điểm tiếp tục chính xác:** Khôi phục các file BGM gốc vào `assets/cafe_v2/audio/bgm`, chạy `python scripts/build_godot_cafe.py` với Godot 4.3/templates, chạy `--script res://tests/test_npc_chemistry_font.gd`, kiểm trên browser, kết nối VPS hiện hành, triển khai PCK và nginx, xác minh header/hiển thị live.
- **Git:** Đã đẩy mã `a98becaabe5523086bfb89b57f3c7fef35910fee` lên `origin/Long` và xác minh SHA từ remote; trạng thái vẫn `verifying` do chưa hoàn tất kiểm thử và triển khai.

## Local preview
- Nhánh làm việc: `codex/fix-cafe-chemistry-font`; bản xem thử dưới đây là ghi nhận cũ.
- Xem Quán học Godot đã xuất tại `http://127.0.0.1:8765/index.html` bằng Python HTTP server, HTML và PCK trả HTTP 200.
- Đây là bản Quán học độc lập phục vụ xem font; chưa kết nối backend và thiếu BGM nguồn, chưa phải toàn bộ web sản phẩm.

- 23/12/2026: Sau khi cập nhật Git, audio gốc đã có trong thư mục assets; bản Godot chưa đồng bộ audio và bộ test tổng chưa chạy lại.

- 23/12/2026: Sau khi cập nhật bản mới, `scripts/check_docs_links.py` báo lỗi tại các tệp trong `.agents/skills/` có sẵn từ Git; chưa xử lý các tệp ngoài phạm vi. `check_task_records.py` PASS.
