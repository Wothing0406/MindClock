# Plan — T218

1. Fix `apps/ios-pwa/src/styles.css` (`.mc-math-inline`) + `apps/ios-pwa/src/lib/mathChemFormatter.ts` (`repairCorruptedLatex`).
2. Fix `apps/ios-pwa/src/components/QuestionDiagramCard.tsx` (strict `subjectCode` gating for every heuristic + cross-subject guard).
3. Fix `services/ios_web_api/app/{security.py,repositories/challenge_repository.py,services/challenge_service.py}` + `services/api/app/services/progression.py`:
   - Repair corrupted LaTeX in `clean_student_text`
   - Rotate formats (`multiple_choice`, `short_answer`, `true_false`) in `load_challenge_deck`
   - Non-leaking TF4 feedback + per-statement a/b/c/d explanation
   - Real local time-of-day wording (sáng/trưa/chiều/tối)
   - Credit `XpLedger(reason='focus_shift_completed')` + include in `STREAK_XP_REASONS`
4. Fix `apps/ios-pwa/src/{lib/offlineStore.ts,lib/apiClient.ts,lib/iosBridge.ts,components/WakeChallengeScreen.tsx,components/CafeGameScreen.tsx,App.tsx}`:
   - Non-leaking local TF4 feedback
   - Fullscreen locked alarm popup without skip/minimize
   - Carry exact `subjectCode` from alarm/question straight into `CafeGameScreen` (`Vào bàn học`)
   - Add direct subject selector in `CafeGameScreen`
   - WebSocket 25s heartbeat ping + fresh token on reconnect
5. Write tests (`pytest` + `vitest`), run full builds, deploy `ios-web-api`, `api`, `ios-pwa` to VPS, verify live endpoints, commit & push `T217` + `T218`.
