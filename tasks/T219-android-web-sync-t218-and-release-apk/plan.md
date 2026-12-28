# Plan — T219

1. Sửa `app/lib/ui/core/widgets/{math_formula_text.dart,question_diagram_card.dart}` và `app/lib/domain/services/diagnostic_question_bank.dart`.
2. Sửa `app/lib/ui/features/guest_shell/views/{wellbeing_and_review_card.dart,morning_question_popup_dialog.dart,mindclock_shell_screen.dart}` và `app/lib/ui/features/cafe/views/{cafe_hub_screen.dart,cafe_landscape_game_screen.dart,godot_cafe_fullscreen_host.dart}`.
3. Nâng đồng bộ `0.3.2+5` / `2026.12.28-t219` / `mindclock-ios-shell-v21` và cập nhật test.
4. Chạy `flutter analyze`, `flutter test`, Web `vitest` + `vite build`, Backend `pytest`, build `app-release.apk`.
5. Upload APK + source lên VPS `dell`, rebuild `api`/`ios-web-api`/`ios-pwa`, verify HTTP 200 & `/download/mindclock-android.apk`, commit & push `origin/main`.
