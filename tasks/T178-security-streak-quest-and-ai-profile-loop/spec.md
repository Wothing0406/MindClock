# Spec — T178

## Acceptance Criteria
- **AC-1 (`recover-quest`):** `POST /v1/streak/recover-quest/start` issues a signed/verified `questToken` bound to 3 real `questionId`s. `POST /v1/streak/recover` with `mode == 'quest'` rejects requests missing `questToken` or fewer than 3 valid answered quest items, before writing `XpLedger` (+5 XP) and bridging the broken streak.
- **AC-2 (`cafe/ws` JWT):** `@router.websocket('/cafe/ws/{channel_id}')` verifies Bearer/query `token` via the same auth verifier as `services/ios_web_api/app/routers.py` (closing with `4401` on missing/invalid token; dev token allowed only when `allow_dev_bearer=True`).
- **AC-3 (Streak Recovery UI Parity):**
  - Web PWA (`TodayDashboardScreen.tsx`): clicking `Cày 3 câu cứu` opens a 3-question quick recovery modal/flow backed by `/v1/streak/recover-quest/start` and submits all 3 answers to `recoverYesterdayStreak('quest', ...)`.
  - Android Flutter (`today_screen.dart`): passes `lostStreakDays`, `onRecoverWithShield`, and `onRecoverWithQuest` to `MindClockStreakFlameBanner`.
- **AC-4 (`modern-web-guidance`):** `npx.cmd -y modern-web-guidance@latest legacy-scan apps/ios-pwa/src --json` exits with `0` findings across `AiPracticeAndTutorScreen.tsx`, `SettingsModal.tsx`, `AuthScreen.tsx`, `TodayDashboardScreen.tsx`.
- **AC-5 (`GDKT_PL` & AI Profile Loop):**
  - `eduskills_adapter.py` maps `'GDKT_PL'` (not only `'GDCD'`) to Economic & Law pedagogy rules.
  - `question_generator.py` injects `errors[].misconceptionVi` and `npcAskedTopics` from `learning_profile_service.py` into Gemini QD764 prompts.
  - `morning_deck_service.py` integrates `synthesize_subject_learning_profile` and `record_practice_outcome_signal`.
  - `TodayFocusRoadmapCard.tsx` syncs `weakTopics` from server profile into step 3.
