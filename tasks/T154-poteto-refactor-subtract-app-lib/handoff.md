# Bàn giao nhiệm vụ — T154

- **Trạng thái cuối:** `done`
- **Đã làm:**
  - Áp dụng `/poteto-mode` Refactoring (`Subtract Before You Add` + `/blast-radius` + `/no-comments`) trên toàn bộ `app/lib`:
    - Giảm từ `143` file Dart (`62.106` tổng dòng / `58.826` dòng không trống) xuống **`97` file Dart (`41.288` tổng dòng / `38.995` dòng không trống)** — cắt bỏ **`46` file** và **`20.818` dòng (`-33,52%` tổng LOC, `-33,71%` non-blank LOC)**, đạt `0` file unreachable từ `main.dart`.
    - Gỡ dead wiring `SoloArenaViewModel`/`PvpGateway`/`CafeNpcGateway`, dọn `assets/arena/` khỏi `app/pubspec.yaml`, thay fallback 2D Flutter cũ bằng `CafeBurnClockDock` (giữ nguyên 100% `GodotCafeFullscreenHost` trên Android), hợp nhất `CommitmentGroupSheet` vào `CommitmentGroupScreen`, gộp `MethodChannelCameraGateway` vào `CameraCaptureGateway`.
    - Chạy `/no-comments` chỉ giữ `16` dòng comment bất biến phần cứng/OS, gom xử lý ngoại lệ ở boundary `MethodChannel`, sửa tra cứu câu hỏi động trong `Sổ tay lỗi sai` và sửa tràn `320dp @ 200%` trên `TodayScreen`/`MindClockStreakFlameBanner`/`MindClockButton`.
- **File/code/docs thay đổi:** `app/pubspec.yaml`, `app/lib/**`, `app/test/**`, `app/integration_test/**`, `docs/00-start/01-hien-trang.md`, `tasks/T154-poteto-refactor-subtract-app-lib/*`.
- **Test đã chạy (`2026-12-08`, Windows 11):**
  - `python final_metrics.py` & `verify_dead_now.py`: `97` file, `41.288` LOC (`-33,52%`), `0` unreachable files.
  - `..\.local-sdk\flutter\bin\flutter.bat analyze --no-pub`: **`No issues found!`**.
  - `..\.local-sdk\flutter\bin\flutter.bat test --no-pub --no-test-assets`: **`01:25 +182: All tests passed!` (`182/182`)**.
  - `.\gradlew.bat :app:testDebugUnitTest --no-daemon`: **`BUILD SUCCESSFUL`**.
  - `.\gradlew.bat assembleRelease --no-daemon` -> `dist/apk/mindclock-release.apk`: **`BUILD SUCCESSFUL`** (`86.242.481` bytes / `82,25 MB`, SHA256 `84A590AE9449738409BB8345DE6D35BEEA52CF2AE915F2E0704F9AC75FAB4962`).
  - `python scripts/check_task_records.py` & `python scripts/check_docs_links.py`: **PASS**.
- **Test chưa chạy/giới hạn:** Chưa cài trực tiếp bản APK mới lên thiết bị Android vật lý trong phiên CLI này (đã xuất sẵn `dist/apk/mindclock-release.apk`).
- **Rủi ro còn lại:** Không có rủi ro mở trên `app/lib`; nếu cần cắt sâu hơn nữa (lên 40–45%) ở vòng sau có thể chuyển ngân hàng câu tĩnh trong `diagnostic_question_bank.dart` sang tệp JSON asset nén.
- **Điểm tiếp tục chính xác:** Kiểm thử smoke APK `dist/apk/mindclock-release.apk` (`82,25 MB`) trên máy Android thật hoặc áp dụng `/poteto-mode` sang thư mục kế tiếp (`services/api` / `game_godot`).
- **Git:** Nhánh `main`, commit `7c7e8ac` đã đồng bộ và push thành công lên `origin/main`.
