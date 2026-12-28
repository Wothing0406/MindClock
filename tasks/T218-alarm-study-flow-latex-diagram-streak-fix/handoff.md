# Handoff — T218

- **Trạng thái:** done
- **Thay đổi chính:**
  - Khóa `QuestionDiagramCard.tsx` theo đúng `subjectCode` (chặn tuyệt đối hình Vật lí `heating_curve` trên đề Hóa học).
  - Sửa `.mc-math-inline` hết scrollbar ngang/dọc (`styles.css`), thêm `repairCorruptedLatex` ở cả `mathChemFormatter.ts`, `MathText.tsx`, `services/ios_web_api/app/security.py`.
  - Xoay vòng đều 3 dạng câu hỏi (`multiple_choice`, `short_answer`, `true_false`) trong `challenge_repository.py`, giữ ưu tiên ma trận/DB.
  - Sửa chấm Đúng/Sai 4 ý không lộ chữ cái ý sai (`a/b/c/d`) ở cả `challenge_service.py` và `offlineStore.ts`; tách giải thích từng ý `a)–d)` và hiển thị bằng `StepExplanationList`.
  - Đồng bộ lời chúc & realtime theo đúng khung giờ thực (`sáng/trưa/chiều/tối`), thêm heartbeat `ping` 25s + đọc token mới cho `/ws/realtime`.
  - Bỏ nút tạm im/bỏ qua trên `WebAlarmRingerModal` & popup báo thức khóa toàn màn hình (`z-index: 9100`); giải xong bấm `Vào bàn học` chuyển thẳng sang `CafeGameScreen` mang đúng `subjectCode` đã giải + thêm bộ chọn môn ngay trên thanh Quán học.
  - Cộng `XpLedger(reason='focus_shift_completed')` khi hoàn thành ca học có chốt bài và thêm vào `STREAK_XP_REASONS` (`progression.py`).
- **Kiểm chứng:** Web `tsc -b` + Vitest `16/16` (`46/46`) + `vite build` (`2.75s`), Backend `ios_web_api` pytest `13/13`, deploy VPS và kiểm tra live HTTP 200.
- **Điểm tiếp tục:** Tiếp tục cải tiến Godot / Flutter Android đồng bộ nếu cần.
