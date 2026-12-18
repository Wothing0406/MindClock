# Plan — T182

1. Backend core & AI (`eduskills_adapter.py`, `curriculum_catalog_service.py`, `question_generator.py`, `gemini_service.py`, `morning_deck_service.py`, `profile_showcase_service.py`, `learning_profile_service.py`, `vnhsge_corpus_analyzer.py`, `vnhsge_dynamic_backup.py`, `demo_ui.py`) + Alembic migration for legacy `CONG_NGHE` rows + `sync_curriculum_and_blueprint.py`.
2. BFF (`services/ios_web_api/app/security.py`, `services/ios_web_api/app/services/alarm_group_service.py`).
3. Web PWA (`apps/ios-pwa/src/lib/catalog.ts`, `TodayDashboardScreen.tsx`, UI components).
4. Android Flutter (`subject_catalog.dart`, `diagnostic_question_bank.dart`, `solo_training_question_bank.dart`, `flutter analyze`).
5. Godot Cafe (`cafe_state.gd` + `scripts/build_godot_cafe.py`).
6. Run full grep check, pytest (`T182`), Web build + vitest, Flutter analyze, Godot headless test, update `tests.md` & `handoff.md`, commit & push.
