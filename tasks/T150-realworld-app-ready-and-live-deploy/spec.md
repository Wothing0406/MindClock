# Spec T150 — Hoàn thiện App sẵn sàng Test Thực Tế

## Mục tiêu & Giải pháp
1. **Tối ưu pin, Reduce Motion & khắc phục treo `pumpAndSettle()` trên `MindClockStreakFlameBanner`:**
   - Chỉ kích hoạt `_pulseCtrl.repeat(reverse: true)` khi `streakDays > 0`, `MediaQuery.disableAnimationsOf(context) == false`, và không ở trong `TestWidgetsFlutterBinding` (hoặc dừng ngay khi chuyển sang `streakDays == 0` / `Reduce Motion`).
   - Giúp màn chính không tốn nhịp render nền khi `streak == 0` hoặc bật Reduce Motion (`AGENTS.md §3`), đồng thời khôi phục toàn bộ widget test `MindClockShellScreen` (`t135`, `t136`, `t137`).
2. **Kiểm định Android Kotlin native (`:app:testDebugUnitTest`):**
   - Giải phóng khóa cache `.local-sdk` và chạy với JBR 21 của Android Studio để xác minh toàn bộ unit test Kotlin (`AlarmRingService`, `AlarmOccurrenceCalculator`, `AlarmSoundResolver`, `AlarmVolumeAndKeyguard`) sau khi `T149` sửa `StudySpeechBridgeHandler.kt`.
3. **Đồng bộ Live Backend (`api-api-1` / `https://api.ieltsoasis.site` & `selfhost-api-1`):**
   - Rebuild Docker images với mã `T149` (`vnhsge_corpus_analyzer.py`, `learning_profile_service.py`, `speech_service.py` với `NPC_TTS_VOICE_PROFILES` & `vietsubSegments`, Bộ đề chuyển QĐ 764) và smoke-test trực tiếp qua HTTP (`/v1/health`, `/v1/exams/corpus-insights`, `/v1/cafe/npc/ask-guest` với `includeAudio: true`).
4. **Đóng gói Product Release APK mới (`dist/apk/mindclock-release.apk`):**
   - Chứa đầy đủ bản WebGL2 Godot 4.3 mới (`43.37 MB`), Android speech bridge mới, Bộ đề chuyển bấm giờ QĐ 764 và báo thức 15 phút tăng dần âm lượng (`T148`), phục vụ cài đặt test trực tiếp trên điện thoại Android thật (và phục vụ thẳng qua `/download` nếu có).

## Acceptance Criteria
- **AC-T150-01:** `MindClockStreakFlameBanner` tôn trọng `Reduce Motion` / `streakDays == 0` và `t135`/`t136`/`t137` + `t148`/`t149` pass `flutter test` + `flutter analyze --no-pub` (`0 issues`).
- **AC-T150-02:** Android Gradle `:app:testDebugUnitTest --no-daemon` chạy `BUILD SUCCESSFUL`.
- **AC-T150-03:** Live Docker `api-api-1` (`:8000` / tunnel `https://api.ieltsoasis.site`) được rebuild và trả `HTTP 200` cho `/v1/health`, `/v1/exams/corpus-insights`, `/v1/cafe/npc/ask-guest` (`includeAudio: true`).
- **AC-T150-04:** `dist/apk/mindclock-release.apk` được build mới thành công, có SHA256 rõ ràng; `check_docs_links.py` & `check_task_records.py` pass; commit & push sạch lên `origin/main`.
