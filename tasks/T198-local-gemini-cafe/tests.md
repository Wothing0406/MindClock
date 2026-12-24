# Kiểm thử
| TC | AC | Kịch bản | Kết quả |
|---|---|---|---|
| TC01 | AC01 | GET nội dung tĩnh và POST đường API local qua cùng origin | PASS (6 test bridge; API local health, NPC fallback và 1 câu luyện tập HTTP thành công, 24/12/2026) |
| TC02 | AC02 | API không chạy hoặc lỗi | PASS (bridge trả 503 khi backend không sẵn sàng) |
| TC03 | AC03 | Gọi cố vấn và tạo câu bằng Gemini với key do người dùng cung cấp | PASS 24/12/2026: cố vấn `isFallback=false`, âm thanh `ttsStatus=ok`, một câu luyện tập `liveGeminiCount=1` qua proxy. Chưa kiểm UI browser. |
| TC04 | AC04 | Kiểm địa chỉ bind, phạm vi proxy và log | PASS (chỉ loopback, từ chối Host/Origin lạ, giới hạn endpoint và body; không log request) |
- Backend: pytest nhóm NPC/T149: 29 PASS, 1 FAIL từ kiểm tra corpus kỳ vọng `blueprint_fallback` nhưng nhận `distilled_17k_blueprint`; ngoài phạm vi kết nối local. Đã kiểm Gemini thật sau khi người dùng tự lưu key.

- Kiểm tài liệu: `check_task_records.py` PASS; `check_docs_links.py` FAIL do các liên kết được báo trong `.agents/skills/` có sẵn từ bản Git trước task.
