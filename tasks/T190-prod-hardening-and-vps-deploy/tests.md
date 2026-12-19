# Tests & Live Production Verification — T190

| TC | Maps to | Kịch bản kiểm thử | Status |
|---|---|---|---|
| TC-1 | AC-1 | `docker compose -f deploy/selfhost/docker-compose.selfhost.yml config --quiet` | PASS (`COMPOSE_CONFIG_OK`) |
| TC-2 | AC-2 | Backend pytest `T185`–`T189` pass với Redis fallback & mock | PASS (`5 passed in 20.23s`) |
| TC-3 | AC-3 | Web PWA `build` + `vitest` + `legacy-scan` | PASS (67 modules, `10/10 files / 31 tests`, `0 findings`) |
| TC-4 | AC-4 | VPS `100.127.204.9`: 7/7 container UP (`healthy`), `alembic current` = `0021_study_sprints_and_alarm_sync (head)`, `/v1/health` & `/api/v1/health` `db=ok, redis=ok`, `/`, `/sw.js`, `/godot-cafe/index.html`, `/download/mindclock-android.apk` `200`, `/v1/lobby/matrix-templates` & `/v1/matrices/vault` `401` (auth-guarded), live 12 bosses & `three_phase_circuit` / `ph_scale_bar` | PASS |
