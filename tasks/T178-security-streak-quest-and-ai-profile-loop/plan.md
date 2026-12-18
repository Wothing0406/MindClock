# Plan — T178

1. Inspect `services/api/app/routes/v1.py` around `L2509-2594` and `L4150-4172`, plus `services/ios_web_api/app/routers.py:693-704`.
2. Implement `POST /v1/streak/recover-quest/start` + 3-answer verification in `POST /v1/streak/recover` and JWT check on `/cafe/ws/{channel_id}`.
3. Update `TodayDashboardScreen.tsx` (`Cày 3 câu cứu` modal + `toSorted`), `AiPracticeAndTutorScreen.tsx` (IME guard), `SettingsModal.tsx` (`autoComplete`), `AuthScreen.tsx` (`replaceChildren`), and `today_screen.dart` (streak banner callbacks + 3-question dialog/sheet if needed).
4. Fix `eduskills_adapter.py` (`GDKT_PL`), wire `learning_profile_service.py` into `question_generator.py`, `morning_deck_service.py`, and `TodayFocusRoadmapCard.tsx`.
5. Run `pytest`, `modern-web-guidance legacy-scan`, `npm run build`, `vitest`, `flutter analyze`, `flutter test`, `check_docs_links.py`, `check_task_records.py`, update `tests.md` & `handoff.md`, commit & push.
