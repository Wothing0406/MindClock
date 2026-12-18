# Spec — T179

## Acceptance Criteria
- **AC-1 (`GET /v1/morning/micro-quiz` & `POST /v1/morning/micro-quiz/submit`):**
  - Resolves today's first `TimetableSlot` subject for the user (fallback: user's primary subject or `TOAN`).
  - Computes progressive tier from `(xp, streak)`:
    - Level 1 (`Khởi động nhẹ`): `xp < 100 or streak < 3` (formula/keyword 4-option MCQ, 10–15s).
    - Level 2 (`Quen nhịp`): `100 <= xp < 350 and streak >= 3` (1-step calculation / T-F).
    - Level 3 (`Vững tay`): `xp >= 350 and streak >= 7` (short application).
  - Wrong answer returns hint without XP penalty or streak loss; correct answer records idempotent `+5 XP` for today and marks `todayMicroQuizDone`.
- **AC-2 (Chuông Sáng 5p Grace & Chống Trì Hoãn):**
  - `WebAlarmRingerModal.tsx` lets user click `Đã dậy (Tạm im 5p)` to silence for 5 minutes while showing countdown + `[Làm 1 câu 15s]`; re-rings up to 2 times if ignored, and closes permanently once the 15s TKB quiz is completed.
- **AC-3 (Ca Học Chính + Quiz TKB + Thẻ Khoe 9:16):**
  - `TodayDashboardScreen.tsx` & Android `today_screen.dart` promote **Ca học tiếp theo & Hẹn giờ vào bàn** (with 1-tap `19:30 / 20:00 / 21:00` chips) and show the **Câu sáng theo TKB** quick card.
  - Web adds 1-tap **`Khoe thẻ`** 9:16 share card modal (PNG download + `navigator.share` fallback).
