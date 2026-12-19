# Tests — T190

| TC | Maps to | Kịch bản kiểm thử | Status |
|---|---|---|---|
| TC-1 | AC-1 | `docker compose -f deploy/selfhost/docker-compose.selfhost.yml config` hợp lệ | pending |
| TC-2 | AC-2 | Backend pytest `T182`–`T189` pass với Redis fallback & mock | pending |
| TC-3 | AC-3 | Web PWA `build` + `vitest` + `legacy-scan` (`0 findings`) | pending |
| TC-4 | AC-4 | VPS container `healthy`, `alembic current` = `0021_study_sprints_and_alarm_sync`, origin health `200 OK` | pending |
