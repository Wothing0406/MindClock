# Plan T150

- [x] Bước 1: Vá `MindClockStreakFlameBanner` (`mindclock_streak_badge.dart`) tôn trọng `Reduce Motion`, `streakDays == 0` và môi trường widget test.
- [x] Bước 2: Chạy `flutter analyze --no-pub` (`0 issues`) và các suite `t135`, `t136`, `t137`, `t147`, `t148`, `t149` (`16/16 passed`).
- [x] Bước 3: Chạy Android Kotlin `:app:testDebugUnitTest --no-daemon` với JBR 21 (`BUILD SUCCESSFUL`).
- [x] Bước 4: Phát hiện và vá 3 lỗi thực tế trên mạng thật: nâng `maxOutputTokens=2048` cho `ask_cafe_npc`, ưu tiên `gemini-3.8-flash-tts` (~`3.0s`) thay cho `gemini-2.5-flash-preview-tts` bị treo `ReadTimeout`, và nén WAV `24kHz -> 12kHz/8kHz` (`< 780 KB`) dưới ngưỡng `850 KB` Binder IPC Android; rebuild `api-api-1` & `selfhost-api-1` và smoke-test thành công qua `https://api.ieltsoasis.site`.
- [x] Bước 5: Build mới `dist/apk/mindclock-release.apk` (`90,301,187` bytes / `86.1 MB`, SHA256 `34DAD9AEF0A1DD1E13AF69D98F2D6A404651E03BEC8F9FF289656D6FF1435BA0`).
- [x] Bước 6: Cập nhật `docs/00-start/01-hien-trang.md`, `handoff.md`, chạy `check_docs_links.py` + `check_task_records.py`, stage chọn lọc và commit/push `T149` + `T150` lên `origin/main`.
