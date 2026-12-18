# Handoff — T179

- **Trạng thái:** `done`
- **Ngày hoàn thành:** 2026-12-18
- **Môi trường đã kiểm chứng:** Local Windows (Python 3.13 `.venv`, Node/Vite 6 + Vitest 2.1.9, Flutter `analyze`, `modern-web-guidance`).

## Tóm tắt thay đổi chính
1. **API Câu Sáng Theo TKB & Độ Khó Tăng Theo EXP (`services/api/`):**
   - `morning_deck_service.py`, `progression.py`, `routes/v1.py`: thêm `GET /v1/morning/micro-quiz` và `POST /v1/morning/micro-quiz/submit`. Tự động chọn môn đầu tiên trong `TimetableSlot` hôm nay, chia 3 mức theo `(xp, streak)` (`Mức 1 · Khởi động nhẹ`, `Mức 2 · Quen nhịp`, `Mức 3 · Vững tay`). Trả lời sai chỉ hiện gợi ý (0 phạt), trả lời đúng cộng `+5 XP` và thắp lửa Chuỗi (`morning_micro_quiz_done`).
2. **Chuông Sáng Tạm Im 5 Phút Chống Trì Hoãn & Thẻ Khoe 9:16 (`apps/ios-pwa/`):**
   - `WebAlarmRingerModal.tsx` & `App.tsx`: nút **`Đã dậy (Tạm im 5p)`** tạm im chuông 5 phút để tỉnh táo; nếu chưa làm câu 15s sẽ reo nhắc lại tối đa 2 lần rồi tự dừng để không phiền trên lớp.
   - `TodayDashboardScreen.tsx` & `ShareMilestoneCardModal.tsx`: hiển thị thẻ **Môn đầu hôm nay**, 3 nút hẹn ca học tối 1 chạm (`19:30`, `20:00`, `21:00`) và nút **`Khoe thẻ`** xuất ảnh Story `9:16`.
3. **Đồng bộ Android Flutter (`app/`):**
   - `remote_personal_flow_repository.dart`, `personal_flow_view_model.dart`, `today_screen.dart`: thêm `fetchMorningMicroQuizIfSignedIn`, `submitMorningMicroQuizIfSignedIn` và thẻ Quiz sáng theo TKB ngay trên màn **Hôm nay**.

## Rủi ro còn lại & Điểm tiếp tục chính xác
- **Điểm tiếp tục chính xác:** Triển khai tiếp các hạng mục hạ tầng/realtime còn lại từ `implementation_plan.md` (Web Push VAPID, Realtime phòng học, Async AI + Vision `uncertain`, Godot Cafe responsive, VPS Ops) hoặc deploy bản `T178` + `T179` lên VPS `100.127.204.9`.
