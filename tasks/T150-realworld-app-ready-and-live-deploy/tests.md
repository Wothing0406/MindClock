# Tests T150

| TC | AC | Mô tả | Lệnh / Cách chạy | Kết quả (`2026-12-08`, Windows 11) |
| --- | --- | --- | --- | --- |
| TC-T150-01 | AC-T150-01 | Flutter static analysis + widget tests (`t135`, `t136`, `t137`, `t147`, `t148`, `t149`) | `flutter analyze --no-pub`, `flutter test ...` | **PASS** (`0 issues`, `+16: All tests passed!`) |
| TC-T150-02 | AC-T150-02 | Android Kotlin native unit tests | `.\gradlew :app:testDebugUnitTest --no-daemon` | **PASS** (`BUILD SUCCESSFUL`) |
| TC-T150-03 | AC-T150-03 | Backend `pytest` (`test_t149*`, `test_reply_speech`, `test_t134`) + Live Docker API & Public Tunnel (`https://api.ieltsoasis.site`) | `pytest` + `docker compose up -d --build api` + `Invoke-RestMethod` | **PASS** (`23 passed`, `ttsStatus=ok`, `model=gemini-3.8-flash-tts`, `isFallback=False`, WAV `< 780 KB`) |
| TC-T150-04 | AC-T150-04 | Release APK build & Docs/Task validation | `flutter build apk --release`, `check_docs_links.py`, `check_task_records.py` | **PASS** (`90,301,187` bytes, SHA256 `34DAD9AEF0A1DD1E13AF69D98F2D6A404651E03BEC8F9FF289656D6FF1435BA0`) |
