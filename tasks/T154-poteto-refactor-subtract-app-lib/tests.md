# Kế hoạch và kết quả kiểm thử — T154

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01, AC-04 | Đo đếm số lượng file Dart, tổng LOC, non-blank LOC, comment LOC và kiểm tra đồ thị reachability từ `app/lib/main.dart` trước & sau refactor | Giảm **30%–50%** tổng LOC so với `62.106` dòng; `0` file unreachable từ `main.dart`; sạch comment thừa | Python audit script (`final_metrics.py` & `verify_dead_now.py`) trên Windows 11 | **PASS** (`2026-12-08`): `143` -> **`97` file Dart (`-46` file)**; tổng LOC `62.106` -> **`41.288` (`-20.818` dòng / `-33,52%`)**; non-blank LOC `58.826` -> **`38.995` (`-19.831` dòng / `-33,71%`)**; comment còn `16` dòng bất biến phần cứng/OS; **`0` file unreachable từ `main.dart`** |
| TC-02 | AC-02 | Phân tích kiểu tĩnh & lint toàn bộ `app/` | `No issues found!` (exit code `0`) | `..\.local-sdk\flutter\bin\flutter.bat analyze --no-pub` | **PASS** (`2026-12-08`): `No issues found! (ran in 4.8s)` |
| TC-03 | AC-03 | Chạy toàn bộ bộ test Flutter (`app/test/`) sau khi dọn dead code | 100% ca test hành vi người dùng thật PASS (`0` failed) | `..\.local-sdk\flutter\bin\flutter.bat test --no-pub --no-test-assets` | **PASS** (`2026-12-08`): **`01:25 +182: All tests passed!`** (`182/182` ca test PASS, `0` failed) |
| TC-04 | AC-03 | Chạy unit test Kotlin native Android (báo thức local, 15m auto-stop, crescendo, boot reschedule) | `BUILD SUCCESSFUL` | `.\gradlew.bat :app:testDebugUnitTest --no-daemon` (`Android Studio1\jbr`) | **PASS** (`2026-12-08`): **`BUILD SUCCESSFUL in 3m`** (`75 actionable tasks: 75 executed`) |
| TC-05 | AC-05 | Build APK release hoàn chỉnh & kiểm tra hồ sơ repo | Xuất `app-release.apk` + cập nhật `dist/apk/mindclock-release.apk`; `check_task_records.py` & `check_docs_links.py` PASS | `.\gradlew.bat assembleRelease` + `python scripts/check_task_records.py` + `python scripts/check_docs_links.py` | **PASS** (`2026-12-08`): **`BUILD SUCCESSFUL`**; cập nhật `dist/apk/mindclock-release.apk` (**`86.242.481` bytes / `82,25 MB`**, giảm `-4,18 MB` so với bản trước, SHA256 `84A590AE9449738409BB8345DE6D35BEEA52CF2AE915F2E0704F9AC75FAB4962`) |

## Cổng theo rủi ro

- Báo thức: giữ bất biến `AlarmSchedulerService`, `AlarmRingScreen`, `MorningQuestionPopupModal` và Kotlin native unit tests (`TC-04` PASS).
- Auth/dữ liệu: giữ nguyên `FirebaseAuthGateway`, `PersonalApiClient`, `GuestWorkspaceRepository`, `LocalStudyFocusRepository` (`account_sync_and_delete_test.dart`, `auth_onboarding_flow_test.dart`, `personal_flow_real_service_test.dart` PASS).
- UI & Game Cafe: giữ nguyên `GodotCafeFullscreenHost` trên Android và toàn bộ luồng đốt giờ/xu/cài đặt/xoay ngang/nhóm cam kết/rèn đề 3 phần THPT (`t102`, `t128`, `t133`, `t136`, `t140`, `t151`, `t152` PASS, không còn tràn ở `320dp @ 200%`).
