# Skill — Tạo tính năng mới chuẩn Vertical Slice cho MindClock

## Khi nào dùng
Khi người dùng yêu cầu thêm một tính năng hoặc cơ chế game/học tập mới (`mode: FEATURE`).

## 6 bước bắt buộc không bỏ sót
1. **Chốt bài toán & ranh giới:** Tính năng này giải quyết pain point nào của học sinh THPT? Nó đụng nhân vật nào trong Khôi/Linh/Minh/Bảo? Có cần ảnh thật không?
2. **Thiết kế contract trước:** Định nghĩa rõ bảng/cột DB, Pydantic schema, endpoint FastAPI (dùng chung Web, Flutter & Godot), trạng thái UI (`loading/empty/error/success`) và copy tiếng Việt tự nhiên.
3. **Phân tích case biên:** Mất mạng, bấm đúp, người dùng chưa đăng nhập, đổi khối/năm học, AI hết quota, thiếu ảnh, xung đột NPC cùng giây.
4. **Dựng DB + API + Logic trước:** Không làm UI giả chờ API; hoàn thiện CRUD/logic backend thật kèm test đơn giản.
5. **Nối Web/Flutter/Godot + dọn ngôn ngữ kỹ thuật:** Tuân thủ `02-ui-student-ux.md` (vùng bấm, mobile, không nhãn kỹ thuật).
6. **Chạy Evidence Gate:** Tự chụp ảnh desktop + mobile, chạy verify script liên quan, ghi bằng chứng vào `DONE.md`, giao `QA_EYES` duyệt và cập nhật `.team/memory/lessons-recent.md`.
