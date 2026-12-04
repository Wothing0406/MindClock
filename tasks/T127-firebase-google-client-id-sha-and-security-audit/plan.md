# Plan T127

1. [x] Đăng ký Android App `com.mindclock.app` (`1:357973416738:android:94c90cdd25a3226505a37b`) + SHA-1 & SHA-256 trên Firebase `mindclock` qua `firebase-tools`, tải `app/android/app/google-services.json` mới và cập nhật `firebase.json`.
2. [x] Cập nhật `services/api/.env`, `services/api/.env.example`, `app/.env`, `app/.env.example` với Web Client ID mới `357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com`.
3. [x] Nâng cấp `FirebaseAuthGateway` (`accounts:signInWithIdp` + `refreshIdToken` cho `goog_`), `PersonalFlowViewModel` (fallback Web Client ID mới khi offline) và giới hạn độ dài `alias[:32]` ở backend.
4. [x] Chờ `flutter build apk --release` hoàn tất, cập nhật `tests.md` / `01-hien-trang.md` / `handoff.md`, chạy `check_docs_links.py` & `check_task_records.py`, commit & push `origin/main`.
