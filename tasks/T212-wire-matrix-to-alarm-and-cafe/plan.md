# Plan — T212

1. Mirror read-only `ExamMatrix` & `ExamMatrixCell` trong `services/ios_web_api/app/db.py`.
2. Thêm `find_active_matrix_context()` và ưu tiên `matrix_topic_ids` trong `services/ios_web_api/app/repositories/challenge_repository.py`.
3. Nối `user_id` + `activeMatrix` trong `services/ios_web_api/app/services/challenge_service.py`.
4. Thêm `activeMatrix` vào type/UI `apps/ios-pwa/src/lib/apiClient.ts` & `WakeChallengeScreen.tsx`.
5. Thêm tải & truyền `activeMatrix*` sang Godot trong `apps/ios-pwa/src/components/CafeGameScreen.tsx`.
6. Thêm state `active_matrix_*`, `fetch_online_active_matrix()`, ưu tiên topic offline & truyền `matrixId` + nhãn UI trong `game_godot/scripts/cafe_state.gd` và `cafe_main_controller.gd`.
7. Viết test `services/ios_web_api/tests/test_t212_matrix_alarm_priority.py`, chạy kiểm thử Godot headless + Web PWA + re-export Godot WebGL2 + gzip.
8. Deploy `ios-web-api` + `ios-pwa` + Godot Web bundle lên VPS `100.127.204.9`, kiểm tra `HTTP 200`, chạy `check_task_records.py`, commit & push `T212`.
