# Plan — T222

- [x] Phase 0: Setup task record, `.team/state.json`, swarm title & `plan.json`
- [x] Phase 1A (`S1-AI-NEUROSYMBOLIC-ELO`): `ai-model-builder` (`057d5ab`) — SymPy Dual-Pass, Adaptive Elo+FSRS-6, JSONL pipeline, `eval_ai_quality.py`, fix `QA-008`
- [x] Phase 1B (`S2-NPC-ARBITER-NOTIF-API`): `npc-notif-builder` (`ec0da38`) — 4-NPC Arbiter, persistent notifications, adaptive bridge on `ios_web_api`
- [x] Phase 1C (`S3-WEB-DESIGN-SYSTEM-POPUPS-WIDGETS`): `web-ux-builder` (`bb0cf64`) — ToastStack, NotificationCenterDrawer, TodayMiniWidgetCard, MasteryReadinessCard, NpcCompanionStrip, 9:16 card, fix `QA-007` & `QA-009`
- [x] Phase 1D (`S4-ANDROID-WIDGET-POPUPS-SYNC`): `android-widget-builder` (`4052fe1`) — Home Screen Widget upgrade + deep-links, Flutter Toast/Notification/Mastery card
- [x] Phase 2: Merge 4 branches (`e3c58ac`), fix follow-ups, unified release bump (`0.4.0+6`, `2027.01.02-t222`, `mindclock-ios-shell-v22`), rebuild Web & Android Release APK (`93,027,878` B)
- [x] Phase 3: Direct Live Chrome CDP Round 2 visual audit (`1280x800` & `390x844`, 0 console error, 0 failed request, 0 overflow, 0 `<44px`, 0 MiniPet overlap, 0 banned jargon) + all Python/Web/Flutter checks
- [x] Phase 4: Deploy live to VPS `dell` (`selfhost-api-1`, `selfhost-ios-web-api-1`, `selfhost-ios-pwa-1` healthy, `app-version` HTTP 200 `2027.01.02-t222` / `0.4.0`, APK HTTP/2 200 `93,027,878` B)
- [x] Phase 5: Write capstone evaluation report (`docs/03-quality/05-bao-cao-danh-gia-he-thong-ai-va-do-an.md`), update records, run doc/task checks & push
