# Bàn giao nhiệm vụ T098

- **Trạng thái cuối:** `verifying` (chờ push `origin/main` + ghi SHA; chưa build APK/chạy Docker Postgres).
- **Đã làm:**
  - Backend (`services/api/app/routes/v1.py`, `services/api/app/services/profile_showcase_service.py`): thêm `_challenge_base_xp` (`10 XP` cơ bản / `15 XP` vận dụng `difficulty==2` / `20 XP` đề ngắn `mini_quiz` hoặc `difficulty>=3`) và `_compute_session_xp_award` (cho phép chuông thử thách ngoài giờ dậy prefix `extra:` nhận XP rèn luyện tối đa 2 phiên/ngày trong khi vẫn giữ chuỗi ngày `streak` & `completedSessions` tối đa `1 lần/ngày`); bổ sung danh hiệu theo mốc XP (`300 -> Chiến binh Bình minh`, `700 -> Tinh anh Bạch Kim`, `1500 -> Học Bá MindClock`).
  - Flutter (`alarm_config.dart`, `guest_workspace_view_model.dart`, `personal_flow_view_model.dart`, `alarm_config_screen.dart`, `mindclock_shell_screen.dart`, `me_guest_screen.dart`): chọn trực tiếp `1 câu hỏi ngắn (+10 XP)` vs `1 đề ngắn (>= 70%) (+20 XP)` và gửi đúng `difficulty` tới `/v1/challenges/next`; chuông ngoài giờ dậy (`isExtraChallenge`) luôn mở được thử thách khi reo và tự gập gợi ý giờ ngủ/đi đường để đặt chuông 3 chạm; thêm mốc Hạng kế tiếp & thẻ `Cách tính EXP, Chuỗi & Báo thức` trên tab `Tôi`.
- **Test đã chạy (03/12/2026, Windows):**
  - Backend `pytest -q` (11 file gồm `test_t098_difficulty_xp_and_extra_alarms.py`, `test_t095`, `test_t085`, `test_t083`, `test_gemini_regen`, `test_api_v1`, `test_cafe_npc_gemini`, `test_progression`, `test_daily_report_streak`, `test_t087`, `test_t088`, chạy SQLite override): **36 passed, 0 failed**.
  - Flutter `flutter analyze --no-pub`: **0 issues**.
  - Flutter `flutter test --no-pub -j 1`: **216/216 passed, 0 failed**.
- **Test chưa chạy/giới hạn:** Chưa chạy nhóm `*_postgres.py` (Docker PostgreSQL đang tắt) và chưa build/test trên máy Android vật lý.
- **Rủi ro còn lại:** Nếu câu `approved_bank` ở các môn ít câu chưa gắn `difficulty=2|3`, mức +15/+20 XP chủ yếu phát huy ngay qua chế độ `1 đề ngắn >= 70%` (`mini_quiz`).
- **Điểm tiếp tục chính xác:** Kiểm thử E2E APK trên thiết bị thật (đặt chuông phụ + thử thách 4 câu `mini_quiz` + Quán Cafe 2D Gemini NPC) hoặc bật Docker PostgreSQL chạy nhóm test `*_postgres.py`.
- **Git:** Đã commit & push lên nhánh `main` tại SHA `40afbcc5b77c5908f5220a9246459713c7ed9df3` (`39a93cc..40afbcc`). Các WIP ngoài phạm vi giữ nguyên chưa commit.
