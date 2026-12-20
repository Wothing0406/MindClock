# Spec — T194 Product Reset & Full Audit

## AC1 — De-bloat & Luồng "Học" vào thẳng phòng học
- Xóa thẻ `MindClock AI` rời khỏi `StudyRoomsPanel` và bỏ tab thừa `Bàn Đốt Giờ`, `Phòng Bạn Bè` rời bên ngoài game; bỏ thanh tiến trình 3 bước dư thừa ở `CafeGameScreen`.
- Bấm `"Học"` / `"Vào bàn học"` đi thẳng vào phòng học trong game đúng môn đã chọn (không qua menu trung gian).
- Link mời `?room=<CODE>` mở thẳng đúng phòng học.

## AC2 — Lịch học, Môn học, Empty State & Boss
- Khi chưa có báo thức và chưa có lịch học: không tự bịa `"Hôm nay cần ôn gì"` (`daily_pick_service.py` trả `hasSchedule: false`).
- Tách bạch rõ **lịch trên trường (`Tiết N`)** và **hẹn giờ học ở nhà (`19:30`)** — không ghi đúp vào `PUT /v1/timetable`.
- Boss arena hỗ trợ đủ 12 môn THPT (thêm `GDKT_PL`, `CONG_NGHE_CN`, `CONG_NGHE_NN`), chọn môn Boss không ghi đè môn bàn học solo, highlight đúng nút môn đang chọn.

## AC3 — Báo thức & Popup câu hỏi khóa nền
- `WebAlarmRingerModal` luôn nằm trên fullscreen Cafe (`80`) và Exam Arena (`160`), `z-index >= 9000`.
- `WakeChallengeScreen` khi mở từ báo thức đang reo phải hiển thị dạng modal toàn màn hình (`position: fixed; inset: 0; z-index: 9100`), khóa hoàn toàn thanh trên/dưới.
- Sửa lớp CSS lỗi `mc-modal-backdrop`/`mc-modal-card` ở modal khôi phục chuỗi (`TodayDashboardScreen.tsx`).

## AC4 — Game 2D Godot: Zero Tofu, NPC 1 môn, Hitbox, Chế độ học
- Tích hợp font fallback MIT (`KaTeX_Main-Regular.ttf` + `KaTeX_AMS-Regular.ttf`) + thay thế ký tự dễ lỗi glyph (`✓`/`✗`/`♪`/`⃗` không có trong `roboto-medium.ttf`).
- Ẩn `mentor_switch_row` (9 nút chọn môn) khi chat với NPC 1 môn (`Thầy Kiên Toán`, `Anh Hải Lý`, ...); rút gọn header & thoại NPC (1–2 câu ngắn gọn); sửa ảnh đại diện bị tràn khung (`clip_contents = true`).
- Thêm collider nội thất cho `cafe-main` & `solo-study-room`, căn chỉnh lại collider `_add_prop` và thu gọn tap hitbox NPC.
- Hoàn thiện 2 chế độ: **Pomodoro 25/5** tự chuyển sang nghỉ 5 phút kèm NPC bước tới hỏi; **Học chuyên sâu** có lịch kiểm tra đột xuất ngẫu nhiên (35%–65% ca) kèm trạng thái hiển thị rõ trên HUD.

## AC5 — Gemini API, LaTeX, Chủ đề & Bảng xếp hạng
- Sửa lỗi cắt JSON do `thinking` tokens và timeout `12s` trong `gemini_service.py` & `question_generator.py`; bỏ `gemini-flash-latest` hay timeout; log rõ HTTP status + lỗi ngắn; không lọc sai `thought: true`.
- Chặn client `subject_code` ghi đè `npc.subject_code` ở backend; dặn Gemini trả công thức `$...$` chuẩn LaTeX và nối `validate_latex_delimiters()` vào pipeline sinh đề.
- Tải danh mục chủ đề đầy đủ 12 môn × lớp 10–12 từ backend thay vì hardcode 3 chủ đề ở frontend.
- Sửa lệch tên trường API ở `ProfileScreen` / `apiClient` cho **Bảng xếp hạng tuần**, **Danh hiệu/Huy hiệu**, **Hạng mùa** và mặc định `lbOptIn`.
- Bọc `<MathText>` cho các chuỗi công thức thô ở Web PWA và nâng cấp `mathChemFormatter.ts` + `math_formula_text.dart` (`alpha`, `P'(x)`, `V_trụ`, `pH`, `U+20D7`).
