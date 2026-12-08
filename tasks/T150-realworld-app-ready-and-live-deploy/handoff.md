# Bàn giao nhiệm vụ T150

- **Trạng thái cuối:** `done`
- **Đã làm:**
  - Vá `MindClockStreakFlameBanner` tôn trọng `Reduce Motion` / `streakDays == 0`, khôi phục `16/16` widget test `t135..t149`.
  - Tối ưu runtime thực tế cho `gemini_service.py` (`maxOutputTokens=2048` tránh cắt cụt JSON) và `speech_service.py` (ưu tiên `gemini-3.8-flash-tts` ~`3s` trên mạng thật + `_compact_wav_for_mobile_ipc` giữ WAV `< 780 KB` dưới ngưỡng `850 KB` Android Binder IPC).
  - Rebuild live Docker `api-api-1` (`https://api.ieltsoasis.site`) & `selfhost-api-1`, xác thực giọng đọc WAV AI thật + phân tích corpus `17.054` câu qua public Cloudflare tunnel.
  - Chạy `:app:testDebugUnitTest --no-daemon` (`BUILD SUCCESSFUL`) và đóng gói `dist/apk/mindclock-release.apk` (`90,301,187` bytes / `86.1 MB`, SHA256 `34DAD9AEF0A1DD1E13AF69D98F2D6A404651E03BEC8F9FF289656D6FF1435BA0`).
- **File/code/docs thay đổi:** `app/lib/ui/core/widgets/mindclock_streak_badge.dart`, `services/api/app/services/gemini_service.py`, `services/api/app/services/speech_service.py`, `docs/00-start/01-hien-trang.md`, `tasks/T150-realworld-app-ready-and-live-deploy/*` (cùng toàn bộ cây `T149`).
- **Test đã chạy:** `flutter analyze --no-pub` (`0 issues`), `flutter test` (`t135..t149` `16/16 passed`), `:app:testDebugUnitTest` (`BUILD SUCCESSFUL`), `pytest` (`23 passed`), live public tunnel `https://api.ieltsoasis.site` smoke test (`ttsStatus=ok`, `gemini-3.8-flash-tts`), `check_docs_links.py` & `check_task_records.py` (`PASS`).
- **Test chưa chạy/giới hạn:** Cần cài APK lên điện thoại Android vật lý để kiểm tra loa ngoài, màn khóa báo thức 15 phút (AD01/AD05) và cảm giác chạm trực tiếp.
- **Rủi ro còn lại:** Tốc độ tải WAV qua mạng 4G yếu phụ thuộc băng thông di động (đã giảm 50% dung lượng WAV nhờ decimation `12kHz`).
- **Điểm tiếp tục chính xác:** Cài đặt `dist/apk/mindclock-release.apk` lên máy Android thật và test luồng Hỏi NPC Voice + Bộ đề chuyển QĐ 764.
- **Git:** Đã stage chọn lọc và push `T149` + `T150` lên `origin/main`.
