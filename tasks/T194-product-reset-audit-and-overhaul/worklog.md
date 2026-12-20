# Worklog — T194

## Phát hiện gốc rễ chính (2026-12-19)
- **Godot tofu boxes (`n⃗`, `[Đúng □]`, `[Sai □]`):** `game_godot/ui/fonts/roboto-medium.ttf` chỉ có 896 glyph, thiếu 22 ký hiệu toán/UI (`U+20D7`, `U+2713`, `U+2717`, `U+2192`, `→`, `⇒`, `∈`, `⊥`, `△`, `∠`, `∀`, `∃`, subscripts, `♪`).
- **Gemini live probe:** `gemini-3.5-flash-lite` & `gemini-flash-lite-latest` trả HTTP 200 nhanh; `gemini-3-flash-preview` ăn thinking tokens gây cắt JSON ở ngân sách nhỏ; `gemini-flash-latest` timeout >15s; `gemini-2.5-*` HTTP 404. Trước đó `question_generator.py` ép timeout `12s` + `thinkingLevel: medium` cho batch 6 câu và `gemini_service.py` không lọc `part.get('thought')`.
- **Web PWA:** `WebAlarmRingerModal` `z-index: 60` bị đè dưới fullscreen `80`/`160`; `WakeChallengeScreen` render inline thay vì modal khóa nền; `mc-modal-backdrop`/`mc-modal-card` không tồn tại; `PUT /v1/timetable` bị ghi đúp lịch học ở nhà `19:30`; BXH tuần/Huy hiệu/Hạng mùa lệch tên trường API.
- **Vòng lặp Godot headless test:**
  1. `T147` fail do `start_pomodoro_break_5m()` gọi trước `open_diagnostic_quiz_session()` làm reset `burn_completed_unclaimed` -> sửa sang `pomodoro_phase = "BREAK_READY"` trước khi mở quiz.
  2. Assertion `CORE_9_BOSS_SUBJECTS != 9` và `lobby_subj_row != 9` -> cập nhật sang `< 12` (12 môn THPT).
  3. Assertion `fallback_text_only` đòi chuỗi `"phụ đề"` -> cập nhật sang `not voice_status_lbl.visible` (đúng thiết kế dialog sạch).
