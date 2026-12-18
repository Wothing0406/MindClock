# Tests — T183

| TC | Maps to | Description | Result (2026-12-18) | Status |
|---|---|---|---|---|
| TC-1 | AC-1 | `ai_system_prompts.py` covers 5 AI roles + 12 GDPT subjects (`CONG_NGHE_CN` & `CONG_NGHE_NN`) and passes student UI zero-jargon test (`test_t183_centralized_system_prompts_and_jargon_free_summary`) | Passed | pass |
| TC-2 | AC-2 | Backend `pytest` verifies `near_limit`, `429 AI_QUOTA_BACKED_UP` auto-backup, owner A/B `403 FORBIDDEN_OWNER`, upstream `429` cooldown, and auto-resume (`test_t183_ai_prompts_quota_backup.py` + regression suite) | **`11 passed, 1 warning in 31.72s`** (mocked upstream + MockTransport 429) | pass |
| TC-3 | AC-3 | Web PWA `tsc -b && vite build` + `vitest run --run` + `modern-web-guidance` + UI jargon scan + BFF `pytest` | Build clean (`7.18s`), **`7 passed (7) / 26 passed (26)`**, `totalFindings: 0` (39 files), BFF `8 passed` | pass |
