# Nhật ký
- 24/12/2026: Bản local dùng server tĩnh 8765, trong khi Godot mặc định gọi API cùng origin; server này không chuyển tiếp yêu cầu đến backend.
- 24/12/2026: Cài API trong runtime ngoài repo trên ổ E; migration SQLite PASS. Dựng cầu nối localhost và test 6 ca PASS; health, cố vấn và tạo câu đều phản hồi qua cầu nối, nhưng hiện là fallback vì chưa có key. Nhóm test API 29 PASS/1 FAIL do kỳ vọng nguồn corpus không trùng hiện trạng.

- 24/12/2026: Người dùng tự lưu key; khởi động lại API local. Cố vấn trả `isFallback=false`, thử TTS có audio; một câu luyện có `liveGeminiCount=1`. Kiểm HTTP tệp export thành công; browser chưa được kiểm trực tiếp.
