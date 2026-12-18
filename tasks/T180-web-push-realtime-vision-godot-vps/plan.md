# Plan — T180

1. Web Push backend (`models.py`, `config.py`, `web_push_service.py`, `v1.py`) + Web PWA (`sw.js`, `iosBridge.ts`, `App.tsx` ErrorBoundary + Suspense skeleton).
2. Realtime `StudyRoomsAndPvpPanel.tsx` (`navigator.share` + room timer/chat sync) & `services/ios_web_api/app/realtime.py` exponential backoff reconnect.
3. AI & Vision (`question_generator.py`, `gemini_service.py`): blurry image -> `uncertain`, `NGU_VAN` rubric, NPC common-concept cache, async execution.
4. Godot (`cafe_main_controller.gd` responsive viewport ratios) + VPS Docker/Uvicorn hardening (`Dockerfile`, `docker-compose.selfhost.yml`).
5. Run pytest, vite build, vitest, Godot headless test, check_task_records, commit & push.
