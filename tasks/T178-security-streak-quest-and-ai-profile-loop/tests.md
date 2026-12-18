# Tests — T178

| TC | Maps to | Description | Status |
|---|---|---|---|
| TC-1 | AC-1 | `POST /v1/streak/recover` (`mode='quest'`) rejects missing/incomplete answers (422) & succeeds with valid 3-answer `questToken` (`test_t177_streak_recovery_and_speed.py`) | passed |
| TC-2 | AC-2 | WS `/v1/cafe/ws/{channel_id}` closes with `4401` on missing/invalid token and accepts valid token (`test_t131_cafe_world_channels_ws.py`) | passed |
| TC-3 | AC-3 | Web `TodayDashboardScreen` 3-question quest modal + `vitest` (25/25) & Flutter `today_screen.dart` `flutter analyze` (0 issues) | passed |
| TC-4 | AC-4 | `npx.cmd -y modern-web-guidance@latest legacy-scan apps/ios-pwa/src --json` returns 0 findings across 37 files | passed |
| TC-5 | AC-5 | `GDKT_PL` pedagogy mapping (`test_t178_ai_profile_and_gdkt_pl.py`) + learning profile injection into Gemini prompt, morning deck & `TodayFocusRoadmapCard` | passed |
