# Plan — T179

1. Add `prepare_morning_micro_quiz` & `submit_morning_micro_quiz` in `services/api/app/services/morning_deck_service.py` + endpoints in `services/api/app/routes/v1.py`.
2. Update `apps/ios-pwa/src/lib/apiClient.ts`, `WebAlarmRingerModal.tsx`, `TodayDashboardScreen.tsx` (plus `ShareMilestoneCardModal.tsx` for 9:16 card).
3. Update `app/lib/data/repositories/remote_personal_flow_repository.dart`, `personal_flow_view_model.dart`, and `today_screen.dart` for Flutter parity.
4. Add unit/integration tests (`test_t179_morning_micro_quiz.py`), run `pytest`, `vite build`, `vitest`, `modern-web-guidance`, `flutter analyze`, update `tests.md` & `handoff.md`, commit & push.
