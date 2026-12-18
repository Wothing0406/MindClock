# T176 — Nâng cấp AI Thinking & Chấm tự luận ngắn, Khớp 100% Schema Alembic/Backup, Gia cố Bảo mật API & Sửa kẹt Gameplay Godot/Web

- **Trạng thái:** `done`
- **Owner:** AI Agent
- **Created:** 2026-12-18
- **Roadmap Slice:** R4 / AI Thinking & Grading Reliability, DB Schema/Backup Integrity, API Security Hardening & Godot/PWA Gameplay Polish

## Mục tiêu
1. Sửa dứt điểm lỗi `AttributeError` âm thầm trong `grade_short_text_answer()` (`gemini_service.py`), nâng cấp cấu hình `thinkingConfig` (`thinkingLevel: 'medium'` + bước suy luận nội bộ `_reasoningScratchpad` + nâng trần `maxOutputTokens`) cho chấm bài tự luận ngắn, trợ giảng và cố vấn Quán Cafe; đồng thời mở rộng `diagram_spec_service.py` & `QuestionDiagramCard.tsx` cho bảng biến thiên tổng quát và mạch điện xoay chiều `RLC`.
2. Đồng bộ tuyệt đối `0` diff giữa Alembic migrations (`0001`–`0018`) và `services/api/app/db/models.py`, bổ sung đủ 16 bảng còn thiếu vào `backup.py`, và dọn sạch `EmailOtpCode` cùng các bảng ví/nhóm/lịch hẹn trong `DELETE /v1/me`.
3. Bít các lỗ hổng bảo mật & lạm dụng API: chặn lộ `instantVerifyCode` khi `APP_ENV=production`, làm sạch mật khẩu cũ khi chủ Gmail đăng nhập Google OAuth lần đầu trên tài khoản chưa xác minh, khóa quyền cập nhật link iCloud toàn hệ thống, khóa `.with_for_update()` + chặn canonical rỗng ở `rescue_bounty`, đồng bộ thưởng Xu Boss với Godot, thu hẹp CORS production, thêm rate-limit/security headers cho `ios_web_api` và tỉa bucket `rate_buckets` tránh rò bộ nhớ.
4. Sửa 3 lỗi kẹt gameplay Godot ↔ Web PWA: nối action `"dodge"` từ nút **Né đòn** trên Web vào `dodge_or_shield_boss_aoe()`, sửa mở trận thử thách lớn mặc định sang chế độ đơn (`IN_BATTLE`) để vòng đỏ cảnh báo kích hoạt thật và không đẻ nhân vật giả ở ghế trống, áp dụng `fpsLimit` vào `Engine.max_fps`, nhả ducking nhạc nền sau khi đọc thoại xong, dọn sạch các chữ `HP/MP/CRIT/EXP` còn sót trong `cafe_state.gd`, sửa nhãn loại câu hỏi và bỏ nút Mic/Camera giả chưa có WebRTC trên `StudyRoomsAndPvpPanel.tsx`.
