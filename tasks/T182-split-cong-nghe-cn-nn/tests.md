# Tests — T182

| TC | Maps to | Description | Result (2026-12-18) | Status |
|---|---|---|---|---|
| TC-1 | AC-1 | Repo-wide Python regex grep (`CONG_NGHE(?!_CN|_NN)\|TECHNOLOGY` + case-insensitive) confirms zero `'TECHNOLOGY': 'CONG_NGHE'` and zero active generic `'CONG_NGHE'` options across UI, BFF, Backend, Flutter, and Godot (only backward-compat aliases & Alembic migration `0018_split_cong_nghe_and_web_push` mapping legacy rows to `CONG_NGHE_CN` remain). | Passed (0 active generic entries) | pass |
| TC-2 | AC-2 | Backend pytest: `Push-Location services/api; .\.venv\Scripts\pytest.exe tests/test_t182_split_technology_subjects.py tests/test_t180_t181_verification.py tests/test_t179_morning_micro_quiz.py tests/test_t178_ai_profile_and_gdkt_pl.py tests/test_t177_streak_recovery_and_speed.py tests/test_t131_cafe_world_channels_ws.py -v` + BFF `Push-Location services/ios_web_api; ..\api\.venv\Scripts\pytest.exe -v` | Backend: `8 passed, 1 warning in 29.36s`; BFF: `8 passed, 1 warning in 10.70s` | pass |
| TC-3 | AC-3 | Web PWA build + Vitest + legacy-scan + Flutter analyze + Godot 4.3 headless & export | Web: `vite build` clean + `6 passed (6) / 25 passed (25)` + `modern-web-guidance` `totalFindings: 0`; Flutter: `No issues found! (ran in 72.3s)`; Godot: `GODOT_HEADLESS_TEST_PASS` & `GODOT_WEB_EXPORT_READY` | pass |
