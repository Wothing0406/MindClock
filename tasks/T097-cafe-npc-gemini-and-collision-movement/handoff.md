# Bàn giao nhiệm vụ T097

- **Trạng thái cuối:** `verifying` (đạt toàn bộ check dev trên Windows, chờ push `origin/main` và ghi SHA; chưa kiểm trên Android vật lý / Docker Postgres đang dừng).
- **Đã làm:**
  - Backend FastAPI: thêm `services/api/app/services/cafe_npc_catalog.py` (14 NPC Quán Cafe kèm `EduSkills-VN` & `speech_register`), `GeminiService.ask_cafe_npc` + `wrap_pixel_vietsub_lines` (`<= 44` ký tự/dòng, tối đa 2 dòng, fallback an toàn khi `429`/timeout), schemas `CafeNpcTurnIn`/`CafeNpcAskRequest` và endpoints `GET /v1/cafe/npcs`, `POST /v1/cafe/npc/ask`.
  - Flutter Domain/Physics 2D: thêm `cafe_map_spec.dart` (tọa độ collider/portal/spawn/NPC đồng bộ 4 map `assets/cafe_v2/maps/*`) và `cafe_movement_engine.dart` (Foot-Hitbox, tách trục X/Y, `cornerSlideTolerancePx = 5.0` tự đẩy né góc bàn, `maxSubStepPx = 2.5` chống xuyên tường mỏng, solid NPC colliders, directional portal + latch).
  - Flutter UI & Client: thêm `cafe_npc_models.dart`, `cafe_npc_gateway.dart`, `remote_cafe_npc_gateway.dart`, `debug_fixture_cafe_npc_gateway.dart`, `cafe_playable_canvas.dart` (`CafePlayableStageCard`), `cafe_npc_dialogue_sheet.dart` (`CafeNpcDialogueDialog`) và nối vào `CafeHubScreen`, `MindClockShellScreen`, `MindClockApp`.
- **Test đã chạy (03/12/2026, Windows):**
  - `cd services/api; .\.venv\Scripts\python.exe -m pytest -q tests/test_cafe_npc_gemini.py tests/test_reply_speech.py`: **11 passed** (SQLite tmp + `MockTransport`).
  - `cd app; flutter analyze --no-pub`: **0 issues** (`No issues found!`).
  - `cd app; flutter test --no-pub -j 1`: **212/212 passed** (gồm `t097_cafe_npc_gemini_and_collision_test.dart` và `t096_v2_01_tabs_popup_and_graphics_test.dart`).
- **Test chưa chạy/giới hạn:** Chưa chạy với live PostgreSQL (Docker đang tắt), chưa gọi trực tiếp Gemini API trên APK Android vật lý.
- **Rủi ro còn lại:** Nếu bật Gemini API live trên production, cần kiểm quota key backend ở `services/api/.env` (không bao giờ gửi key xuống client).
- **Điểm tiếp tục chính xác:**
  1. Nếu triển khai góp ý `/ponytail` ngay khi mở máy lại (tạo `T098` trước khi sửa code):
     - Cho chọn rõ `1 câu ngắn` (`mcq`) vs `1 đề ngắn >= 70%` (`mini_quiz`) ngay trên `AlarmConfigScreen` + thu gọn phần tính giờ ngủ thành tuỳ chọn gập gọn (mặc định tắt với báo thức trong ngày).
     - Cho phép tạo thêm báo thức thử thách ngoài giờ dậy sáng (gỡ giới hạn cứng 1 lượt/ngày ở `AlarmRingScreen` & backend `already_completed_today`, chỉ giới hạn **chuỗi ngày** tính tối đa 1 lần/ngày còn câu làm thêm vẫn nhận XP/mastery).
     - Thay `xp_val = 10` cố định trong `services/api/app/routes/v1.py` bằng hệ số XP theo `difficulty` & `mini_quiz`, đồng thời nối ngưỡng Danh hiệu/Hạng rõ ở tab `Tôi`.
     - Thêm 1 thẻ/mục giải thích ngắn (`Báo thức · Chuỗi · Danh hiệu`) ngay trong Profile để user mới nhìn 5 giây hiểu ngay (mất chuỗi chỉ đưa `streak` về 0, giữ nguyên tổng XP/Lv/`bestStreak`/Hạng).
  2. Hoặc build/test APK `T097` trên máy Android vật lý gọi live `/v1/cafe/npc/ask`.
- **Git:** Đã commit & push nhánh `main` tại SHA `569f7493790b638c0d91da33b71463a9f90ce098` (`4de30e6..569f749`). Các WIP ngoài phạm vi (`assets/cafe_v2/`, `.forge/`, `.agents/skills/`, `.idea/`) được giữ nguyên chưa commit.
