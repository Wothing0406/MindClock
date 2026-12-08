# T150 — Hoàn thiện App sẵn sàng test thực tế (Live Gemini 3.8 TTS <780KB Binder-Safe, Flame Settle & Product APK)

- **Trạng thái:** `done`
- **Mục tiêu:** Vá các điểm nghẽn thực tế khi test trên thiết bị thật & mạng thật (`MindClockStreakFlameBanner` treo `pumpAndSettle()`/tốn pin khi `streak == 0` hoặc `Reduce Motion`; `ask_cafe_npc` bị cắt cụt JSON trên `gemini-3-flash-preview` ở `900` tokens; `gemini-2.5-flash-preview-tts` bị treo `ReadTimeout` trên `v1beta`; và WAV `24kHz` dài `> 850 KB` vượt ngưỡng Android Binder IPC), chạy `:app:testDebugUnitTest`, rebuild live Docker API (`api-api-1` & `selfhost-api-1` cho `https://api.ieltsoasis.site`), xuất mới `dist/apk/mindclock-release.apk` và push đồng bộ `T149` + `T150` lên `origin/main`.
- **Nguồn yêu cầu:** Yêu cầu trực tiếp từ Long (`2026-12-08`): `"hoàn thiện app test thực tế"`.
- **Chủ sở hữu/reviewer:** AI Coding Agent / Long.
- **Phạm vi file thay đổi (`T150` trên nền `T149`):**
  - `app/lib/ui/core/widgets/mindclock_streak_badge.dart`
  - `services/api/app/services/gemini_service.py`
  - `services/api/app/services/speech_service.py`
  - `docs/00-start/01-hien-trang.md`
  - `tasks/T150-realworld-app-ready-and-live-deploy/`
  - Live Docker `api-api-1`, `selfhost-api-1` & `dist/apk/mindclock-release.apk`
- **Liên quan:** `T147`, `T148`, `T149`
- **Source refs đã đọc:** `AGENTS.md §3–5`, `tasks/T149-redesign-thpt-pipeline-and-npc-voice/handoff.md`, `mindclock_streak_badge.dart`, `StudySpeechBridgeHandler.kt`, `personal_api_client.dart`, `gemini_service.py`, `speech_service.py`, `services/api/docker-compose.yml`.
- **Điểm tiếp tục:** Cài `dist/apk/mindclock-release.apk` lên điện thoại Android thật để trải nghiệm giọng đọc Gemini 3.8 TTS + Vietsub của NPC và Bộ đề chuyển QĐ 764 qua `https://api.ieltsoasis.site`.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại.
- [x] Đã xác định mâu thuẫn/điểm chưa rõ và cập nhật hoặc ghi quyết định.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường.
- [x] Docs chuẩn được cập nhật.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.
