# Spec — T218

## Acceptance Criteria
- **AC-1 (Hình minh họa đúng môn):** Câu Hóa học (tristearin, xà phòng hóa, đun nóng) KHÔNG BAO GIỜ vẽ hình Vật lí (`heating_curve`, `pv_diagram`, `magnetic_loop`, `wave_circuit`). Mọi rule trong `QuestionDiagramCard.tsx` khóa theo `subjectCode`.
- **AC-2 (LaTeX chuẩn & không scrollbar con):**
  - `.mc-math-inline` dùng `display: inline; overflow: visible;` — không hiện thanh cuộn ngang/dọc trên công thức trong dòng.
  - Tự động phục hồi LaTeX bị nuốt backslash (`\f`→`rac{`, `\t`→`ext{`/`imes`, `\n` chen trước `rac{`) ở cả backend (`security.py`) và frontend (`mathChemFormatter.ts`).
- **AC-3 (Đúng/Sai 4 ý không lộ đáp án & giải thích từng ý):**
  - Khi làm sai, chỉ báo số ý đúng/sai (VD `Đã khớp 3/4 ý — còn 1 ý chưa đúng`), KHÔNG báo `"nhầm ở ý b"`.
  - Khi xong, hiển thị rõ giải thích tách dòng từng ý `a)`, `b)`, `c)`, `d)` bằng `StepExplanationList`.
- **AC-4 (Xoay vòng 3 dạng câu hỏi):** `load_challenge_deck` trộn đều `multiple_choice`, `short_answer`, `true_false` theo môn (không chỉ trả toàn Đúng/Sai).
- **AC-5 (Thông báo đúng khung giờ thật & Realtime ổn định):**
  - Lời chúc hoàn thành & sự kiện realtime `member_awake_completed` theo giờ địa phương (`sáng / trưa / chiều / tối`), không cứng `"bài sáng nay"` vào buổi tối.
  - WebSocket `/ws/realtime` gửi heartbeat `ping` mỗi 25s và đọc token mới nhất khi reconnect.
- **AC-6 (Luồng Báo thức → Bàn học liền mạch, đúng môn, không bỏ qua):**
  - Popup câu hỏi báo thức luôn khóa toàn màn hình (`z-index: 9100`), không có nút thu nhỏ / bỏ qua mở màn / bỏ qua miễn phí.
  - Giải xong bấm `Vào bàn học` chuyển thẳng vào `Game Cafe` (`solo-study-room`) mang đúng `subjectCode` của báo thức/câu hỏi vừa giải (không rơi về `TOAN` hay văng ra trang chủ).
  - Thêm bộ chọn nhanh `Môn học` ngay đầu màn `CafeGameScreen` để đổi môn trực tiếp trong bàn học.
- **AC-7 (Cơ cấu tính Chuỗi nhất quán):**
  - Hoàn thành câu báo thức (`challenge_correct`) HOẶC hoàn thành ca học có chốt bài (`focus_shift_completed`) đều ghi `XpLedger` và được tính vào `STREAK_XP_REASONS` (+1 ngày chuỗi / ngày).
