# Handoff — T222

- **Trạng thái:** `done`
- **Nhánh & Commit:** `main` — code commit `d180af4` (đã đẩy `origin/main`), merge `e3c58ac` (`057d5ab`, `ec0da38`, `bb0cf64`, `4052fe1`).
- **Tóm tắt thay đổi:**
  - `services/api/`: nối `sympy_verifier` + `science_verifier` vào `ai_dual_pass_verifier.py`/`question_generator.py`, thêm `adaptive_elo.py` (`v1_adaptive.py`), `training_event_logger.py`, `npc_dialogue_arbiter.py` (`v1_npc_arbiter.py`), đóng `QA-008`.
  - `services/ios_web_api/`: thêm `models.py` (`UserNotification`, `AdaptiveTopicState`), `notification_inbox_service.py`, `adaptive_proxy_service.py`, `/api/v1/notifications*`, `/api/v1/npc/arbiter/turn`, `/api/v1/adaptive/*`.
  - `apps/ios-pwa/`: `ToastStack`, `NotificationCenterDrawer`, `TodayMiniWidgetCard`, `MasteryReadinessCard`, `NpcCompanionStrip`, `ShareMilestoneCardModal` (`createPortal`), đóng `QA-007` & `QA-009`.
  - `app/`: nâng cấp Android Home Screen Widget (`✓`, chuỗi, độ vững, 2 nút 1 chạm deep-link), `MindClockToast`, `NotificationCenterSheet`, `MasteryReadinessCard`, fix `wellbeing_and_review_card.dart` overflow, build APK `0.4.0+6` (`93,027,878` B, SHA-256 `642A7D47A3474114E50747C02CD2EE50177F5B15F9446F5E45AC55B687C626D3`).
  - `scripts/` & `docs/03-quality/`: `export_dataset.py`, `eval_ai_quality.py`, `eval_ai_quality_metrics.json`, `05-bao-cao-danh-gia-he-thong-ai-va-do-an.md`.
- **Kiểm tra live VPS `dell`:**
  - `selfhost-api-1`, `selfhost-ios-web-api-1`, `selfhost-ios-pwa-1`, `selfhost-postgres-1`, `selfhost-redis-1`: `healthy`.
  - `https://mindclock.online/api/v1/app-version`: `HTTP 200` (`2027.01.02-t222` / `0.4.0` / `6`).
  - `https://mindclock.online/download/mindclock-android.apk`: `HTTP/2 200` (`93,027,878` B).
- **Rủi ro / `UNVERIFIED`:**
  - Chưa test tay cài APK & ghim Widget trên điện thoại Android thật qua `adb`.
  - Chưa chạy eval Gemini API trả phí trực tiếp (để bảo toàn quota).
  - Chưa chạy lại full 202 test Flutter sau bản vá `wellbeing_and_review_card.dart` (8/8 test T222+T177 & `flutter analyze` đã pass).
- **Điểm tiếp tục chính xác:** Kiểm thử thực địa trên điện thoại Android thật (cài `mindclock-android.apk` `0.4.0+6`, ghim Widget 4x3, bấm `Vào bàn học` & `Báo thức`), và chạy 1 lượt eval nhỏ với `GEMINI_MOCK_MODE=false` khi cần đo độ chính xác live LLM.
