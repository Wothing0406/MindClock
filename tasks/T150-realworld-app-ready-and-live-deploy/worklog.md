# Worklog T150

## 2026-12-08
- Vá `MindClockStreakFlameBanner` trong `mindclock_streak_badge.dart`: dừng `AnimationController.repeat()` khi `streakDays == 0`, `Reduce Motion == true` hoặc trong `TestWidgetsFlutterBinding` -> toàn bộ `t135`, `t136`, `t137`, `t148`, `t149` pass `16/16` không còn timeout `pumpAndSettle()`.
- Khi smoke-test trực tiếp lên `https://api.ieltsoasis.site`, phát hiện 3 lỗi thực tế mà mock test không thấy:
  1. `ask_cafe_npc` trên `gemini-3-flash-preview` với `maxOutputTokens=900` bị cắt cụt JSON ở ký tự 194 do thinking budget -> nâng lên `2048` (`isFallback=False`).
  2. `gemini-2.5-flash-preview-tts` bị treo `ReadTimeout` trên `v1beta` -> bổ sung `_ordered_tts_models` tự động ưu tiên `gemini-3.8-flash-tts` (~`2.99s` sinh WAV thật) trên mạng live, vẫn giữ nguyên model cấu hình khi chạy `MockTransport`.
  3. Câu trả lời dài ~23 giây ở `24kHz` tạo WAV `1.13 MB` vượt ngưỡng `850 KB` Binder IPC của Android -> bổ sung `_compact_wav_for_mobile_ipc` hạ tần số lấy mẫu có lọc chống răng cưa xuống `12kHz`/`8kHz` khi `> 780 KB`.
- Rebuild cả `api-api-1` và `selfhost-api-1`, chạy `:app:testDebugUnitTest` (`BUILD SUCCESSFUL`) và xuất `dist/apk/mindclock-release.apk` (`90,301,187` bytes, SHA256 `34DAD9AEF0A1DD1E13AF69D98F2D6A404651E03BEC8F9FF289656D6FF1435BA0`).
