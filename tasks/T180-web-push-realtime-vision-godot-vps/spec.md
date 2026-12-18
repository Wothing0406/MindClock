# Spec — T180 (Đợt 2)

## Acceptance Criteria
- **AC-1 (Web Push VAPID & ErrorBoundary):**
  - Backend stores `WebPushSubscription` (`endpoint`, `p256dh`, `auth`) per user (`POST /v1/push/subscribe`, `DELETE /v1/push/subscribe`, `GET /v1/push/vapid-public-key`) and provides `web_push_service.py` (with `pywebpush` / VAPID env keys, graceful no-op when unconfigured).
  - `apps/ios-pwa/public/sw.js` handles `push` events (`showNotification`) and offline chunk fallback; `apps/ios-pwa/src/App.tsx` wraps lazy screens in `<ErrorBoundary>` + clean skeleton fallback (`<Suspense>`).
- **AC-2 (Realtime Phòng Học & Redis Backoff):**
  - `StudyRoomsAndPvpPanel.tsx` synchronizes Pomodoro timer state & chat messages across members cleanly and uses `navigator.share` (with clipboard fallback) on Invite.
  - `services/ios_web_api/app/realtime.py` reconnects `_redis_listen_loop` with exponential backoff on transient Redis errors.
- **AC-3 (Async AI + NPC Cache + Vision `uncertain` + Ngữ văn Rubric):**
  - `question_generator.py`: `generate_exam_or_practice_set` async + non-blocking (`run_in_threadpool` / `asyncio.to_thread`), caches common NPC concept answers, returns `'uncertain'` (never forced `is_correct=False`) when handwritten image is blurry/glared, and supports `NGU_VAN` essay rubric grading.
- **AC-4 (Godot Cafe Responsive Mobile):**
  - `game_godot/scripts/cafe_main_controller.gd` computes panel sizes and drag/camera bounds dynamically from `get_viewport_rect().size` instead of hardcoded `540–960px` and `1280x720`.
- **AC-5 (VPS Ops Hardening):**
  - `services/api/Dockerfile`, `services/ios_web_api/Dockerfile`, `deploy/selfhost/docker-compose.selfhost.yml`: Uvicorn `--proxy-headers --forwarded-allow-ips=*`, Docker `json-file` log rotation (`max-size: 20m, max-file: 3`), and nightly `pg_dump` backup service.
